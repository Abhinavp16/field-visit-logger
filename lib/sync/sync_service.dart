import 'dart:math';

import '../models/visit.dart';
import '../data/visit_repository.dart';
import 'visit_api.dart';

class SyncService {
  SyncService(
    this.repository,
    this.api, {
    DateTime Function()? now,
    Random? random,
  }) : _now = now ?? DateTime.now,
       _random = random ?? Random();
  final VisitRepository repository;
  final VisitApi api;
  final DateTime Function() _now;
  final Random _random;
  Future<void>? _active;
  bool _passRequested = false;
  bool _forceRequested = false;
  bool _recovered = false;

  Future<void> sync({bool force = false}) {
    _forceRequested = _forceRequested || force;
    // Coalesce triggers, including saves made while an upload is awaiting a response.
    _passRequested = true;
    return _active ??= _drain().whenComplete(() => _active = null);
  }

  Future<void> _drain() async {
    if (!_recovered) await _recoverInterruptedUploads();
    do {
      _passRequested = false;
      final force = _forceRequested;
      _forceRequested = false;
      for (final visit in await repository.getUnsynced()) {
        if (!force && (visit.nextRetryAt?.isAfter(_now()) ?? false)) continue;
        await _send(visit);
      }
    } while (_passRequested);
  }

  Future<void> _recoverInterruptedUploads() async {
    // A previous process may have stopped between upload and acknowledgement.
    for (final visit in await repository.getUnsynced()) {
      if (visit.syncStatus == SyncStatus.syncing) {
        await repository.update(
          visit.copyWith(syncStatus: SyncStatus.pending, clearFailure: true),
        );
      }
    }
    _recovered = true;
  }

  Duration _retryDelay(int previousAttempts) {
    // Double from five seconds, add up to 20% jitter, then cap at five minutes.
    final baseMs = 5000 << min(6, previousAttempts);
    final jitterMs = _random.nextInt(baseMs ~/ 5);
    return Duration(milliseconds: min(300000, baseMs + jitterMs));
  }

  Future<void> _send(Visit visit) async {
    final sending = visit.copyWith(
      syncStatus: SyncStatus.syncing,
      attempts: visit.attempts + 1,
      clearFailure: true,
    );
    await repository.update(sending);
    try {
      await api.upload(sending);
    } on Exception catch (error) {
      await repository.update(
        sending.copyWith(
          syncStatus: SyncStatus.failed,
          lastError: error.toString(),
          nextRetryAt: _now().add(_retryDelay(visit.attempts)),
        ),
      );
      return;
    }
    await repository.update(sending.copyWith(syncStatus: SyncStatus.synced));
  }
}
