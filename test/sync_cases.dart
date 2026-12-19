import 'package:field_visit_logger/models/visit.dart';
import 'package:field_visit_logger/sync/sync_service.dart';
import 'package:field_visit_logger/sync/visit_api.dart';
import 'fakes/in_memory_visit_repository.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

class Fixture {
  DateTime now = DateTime(2026, 1, 1);
  final db = MemoryVisits();
  final api = FakeVisitApi(latency: Duration.zero);
  late final service = SyncService(db, api, now: () => now);
  Future<void> seed([SyncStatus status = SyncStatus.pending]) => db.insert(
    Visit(
      id: 'one',
      shopName: 'Shop',
      createdAt: now,
      outcome: VisitOutcome.order,
      syncStatus: status,
    ),
  );
}

final cases = <String, Future<void> Function()>{
  'storage round trip preserves delivery metadata and note': () async {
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
    for (final field in visit.toMap().entries) {
      check(stored.toMap()[field.key] == field.value, 'Lost ${field.key}');
    }
  },
  'success marks visit synced': () async {
    final f = Fixture();
    await f.seed();
    await f.service.sync();
    check(
      f.db.visit.syncStatus == SyncStatus.synced && f.api.acceptedCount == 1,
      'missing upload',
    );
  },
  'failure persists exponential delay with capped jitter': () async {
    final f = Fixture();
    await f.seed();
    f.api.failureRate = 1;
    for (final seconds in [5, 10, 20, 40, 80, 160, 300, 300]) {
      await f.service.sync();
      final v = f.db.visit;
      check(
        v.syncStatus == SyncStatus.failed && v.lastError != null,
        'failure state',
      );
      final ms = v.nextRetryAt!.difference(f.now).inMilliseconds;
      check(
        ms >= seconds * 1000 && ms <= seconds * 1200 && ms <= 300000,
        'bad delay: $ms',
      );
      f.now = v.nextRetryAt!;
    }
  },
  'early retry waits, due retry clears error': () async {
    final f = Fixture();
    await f.seed();
    f.api.offline = true;
    await f.service.sync();
    f.api.offline = false;
    await f.service.sync();
    check(f.api.calls == 1, 'retried early');
    f.now = f.db.visit.nextRetryAt!;
    await f.service.sync();
    final v = f.db.visit;
    check(
      v.syncStatus == SyncStatus.synced &&
          v.attempts == 2 &&
          v.nextRetryAt == null &&
          v.lastError == null,
      'retry did not recover',
    );
  },
  'lost acknowledgement does not duplicate accepted visit': () async {
    final f = Fixture();
    await f.seed();
    f.api.timeoutAfterAccept = true;
    await f.service.sync();
    check(
      f.api.acceptedCount == 1 && f.db.visit.syncStatus == SyncStatus.failed,
      'expected lost acknowledgement',
    );
    await f.service.sync(force: true);
    check(
      f.api.calls == 2 &&
          f.api.acceptedCount == 1 &&
          f.db.visit.syncStatus == SyncStatus.synced,
      'duplicate',
    );
  },
  'a visit saved during an upload gets a second pass': () async {
    final f = Fixture();
    await f.seed();
    final first = f.service.sync();
    await Future<void>.delayed(Duration.zero);
    check(f.api.calls == 1, 'upload did not start');
    await f.db.insert(
      Visit(
        id: 'two',
        shopName: 'Second',
        createdAt: f.now,
        outcome: VisitOutcome.closed,
      ),
    );
    await Future.wait([first, f.service.sync()]);
    check(
      f.api.calls == 2 &&
          f.api.acceptedCount == 2 &&
          (await f.db.getUnsynced()).isEmpty,
      'missed new visit',
    );
  },
  'overlapping calls upload once': () async {
    final f = Fixture();
    await f.seed();
    await Future.wait([f.service.sync(), f.service.sync()]);
    check(f.api.calls == 1, 'duplicate call');
  },
  'startup resets interrupted upload before sending': () async {
    final f = Fixture();
    await f.seed(SyncStatus.syncing);
    await f.service.sync();
    check(
      f.db.history[1] == SyncStatus.pending &&
          f.db.visit.syncStatus == SyncStatus.synced,
      'recovery',
    );
  },
};
