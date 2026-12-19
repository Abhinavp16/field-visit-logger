import 'package:field_visit_logger/models/visit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/in_memory_visit_repository.dart';

void main() {
  test('counts older unsynced visits and updates after delivery', () async {
    final db = InMemoryVisitRepository();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(milliseconds: 1));
    Visit visit(String id, DateTime time, SyncStatus status) => Visit(
      id: id,
      shopName: id,
      outcome: VisitOutcome.closed,
      createdAt: time,
      syncStatus: status,
    );
    final failed = visit('failed', yesterday, SyncStatus.failed);
    await db.insert(failed);
    await db.insert(visit('pending', yesterday, SyncStatus.pending));
    await db.insert(visit('syncing', yesterday, SyncStatus.syncing));
    await db.insert(visit('done', yesterday, SyncStatus.synced));
    await db.insert(visit('today', today, SyncStatus.pending));
    final counts = expectLater(
      db.watchOlderUnsyncedCount(),
      emitsInOrder([3, 2]),
    );
    await db.update(failed.copyWith(syncStatus: SyncStatus.synced));
    await counts;
    expect((await db.watchToday().first).single.id, 'today');
  });
}
