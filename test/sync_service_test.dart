import 'dart:async';
import 'dart:math';

import 'package:field_visit_logger/models/visit.dart';
import 'package:field_visit_logger/sync/sync_service.dart';
import 'package:field_visit_logger/sync/visit_api.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/in_memory_visit_repository.dart';

class _GatedApi extends FakeVisitApi {
  _GatedApi() : super(latency: Duration.zero);
  final started = Completer<void>();
  final release = Completer<void>();

  @override
  Future<void> upload(Visit visit) async {
    if (!started.isCompleted) started.complete();
    await release.future;
    await super.upload(visit);
  }
}

class _BrokenApi implements VisitApi {
  @override
  Future<void> upload(Visit visit) async => throw StateError('Upload failed');
}

void main() {
  test('storage round trip keeps every visit field', () {
    final time = DateTime(2026, 12, 19, 23, 59, 59, 999);
    final visit = Visit(
      id: 'a',
      shopName: 'Shop',
      outcome: VisitOutcome.followUp,
      note: 'Tomorrow',
      createdAt: time,
      attempts: 3,
      syncStatus: SyncStatus.failed,
      lastError: 'Offline',
      nextRetryAt: time.add(const Duration(seconds: 20)),
    );
    final stored = Visit.fromMap(visit.toMap());
    expect(stored.id, visit.id);
    expect(stored.shopName, visit.shopName);
    expect(stored.outcome, visit.outcome);
    expect(stored.note, visit.note);
    expect(stored.createdAt, visit.createdAt);
    expect(stored.attempts, visit.attempts);
    expect(stored.syncStatus, visit.syncStatus);
    expect(stored.lastError, visit.lastError);
    expect(stored.nextRetryAt, visit.nextRetryAt);
  });

  group('SyncService', () {
    late DateTime now;
    late InMemoryVisitRepository repository;
    late FakeVisitApi api;
    late SyncService service;

    setUp(() async {
      now = DateTime(2026);
      repository = InMemoryVisitRepository();
      api = FakeVisitApi(latency: Duration.zero);
      service = SyncService(
        repository,
        api,
        now: () => now,
        random: Random(42),
      );
      await repository.insert(
        Visit(
          id: 'one',
          shopName: 'Shop',
          createdAt: now,
          outcome: VisitOutcome.order,
        ),
      );
    });

    test('an upload Error leaves the visit eligible for retry', () async {
      final broken = SyncService(repository, _BrokenApi(), now: () => now);
      await broken.sync();
      expect(repository.visit.syncStatus, SyncStatus.failed);
      expect(repository.visit.lastError, contains('Upload failed'));
      expect(repository.visit.nextRetryAt, isNotNull);
      now = repository.visit.nextRetryAt!;
      await service.sync();
      expect(repository.visit.syncStatus, SyncStatus.synced);
    });

    test('success marks the visit synced', () async {
      await service.sync();
      expect(repository.visit.syncStatus, SyncStatus.synced);
      expect(api.acceptedCount, 1);
    });

    test(
      'failure backs off exponentially with jitter capped at five minutes',
      () async {
        api.failureRate = 1;
        for (final seconds in [5, 10, 20, 40, 80, 160, 300, 300]) {
          await service.sync();
          final visit = repository.visit;
          expect(visit.syncStatus, SyncStatus.failed);
          expect(visit.lastError, isNotEmpty);
          final retry = visit.nextRetryAt!;
          expect(
            retry.difference(now).inMilliseconds,
            inInclusiveRange(seconds * 1000, min(seconds * 1200 - 1, 300000)),
          );
          now = retry;
        }
      },
    );

    test('early retry waits and a due retry clears the error', () async {
      api.offline = true;
      await service.sync();
      api.offline = false;
      await service.sync();
      expect(api.calls, 1);
      now = repository.visit.nextRetryAt!;
      await service.sync();
      expect(repository.visit.syncStatus, SyncStatus.synced);
      expect(repository.visit.attempts, 2);
      expect(repository.visit.nextRetryAt, isNull);
      expect(repository.visit.lastError, isNull);
    });

    test('lost acknowledgement does not duplicate the visit', () async {
      api.timeoutAfterAccept = true;
      await service.sync();
      expect(api.acceptedCount, 1);
      expect(repository.visit.syncStatus, SyncStatus.failed);
      await service.sync(force: true);
      expect(api.calls, 2);
      expect(api.acceptedCount, 1);
      expect(repository.visit.syncStatus, SyncStatus.synced);
    });

    test('a save during upload gets a second pass', () async {
      final gated = _GatedApi();
      final worker = SyncService(repository, gated);
      final first = worker.sync();
      await gated.started.future;
      await repository.insert(
        Visit(
          id: 'two',
          shopName: 'Second',
          createdAt: now,
          outcome: VisitOutcome.closed,
        ),
      );
      final second = worker.sync();
      gated.release.complete();
      await Future.wait([first, second]);
      expect(gated.calls, 2);
      expect(gated.acceptedCount, 2);
      expect(await repository.getUnsynced(), isEmpty);
    });

    test('overlapping sync calls upload once', () async {
      await Future.wait([service.sync(), service.sync()]);
      expect(api.calls, 1);
    });

    test('startup resets syncing to pending before upload', () async {
      await repository.update(
        repository.visit.copyWith(syncStatus: SyncStatus.syncing),
      );
      repository.history.clear();
      await service.sync();
      expect(repository.history, [
        SyncStatus.pending,
        SyncStatus.syncing,
        SyncStatus.synced,
      ]);
    });
  });
}
