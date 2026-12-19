import 'package:field_visit_logger/data/sqflite_visit_repository.dart';
import 'package:field_visit_logger/models/visit.dart';
import 'package:field_visit_logger/sync/sync_service.dart';
import 'package:field_visit_logger/sync/visit_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('offline visit survives SQLite reopen and syncs once', (
    tester,
  ) async {
    final name = 'review_${DateTime.now().microsecondsSinceEpoch}.db';
    final path = p.join(await getDatabasesPath(), name);
    var store = SqfliteVisitRepository(fileName: name);
    addTearDown(() async {
      await store.close();
      await deleteDatabase(path);
    });
    final old = Visit(
      id: 'old',
      shopName: 'Yesterday',
      outcome: VisitOutcome.closed,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    );
    await store.insert(old);
    expect(await store.watchOlderUnsyncedCount().first, 1);
    await store.update(old.copyWith(syncStatus: SyncStatus.synced));
    expect(await store.watchOlderUnsyncedCount().first, 0);
    await store.saveSimulation(true);
    await store.insert(
      Visit(
        id: 'one',
        shopName: 'Shop',
        outcome: VisitOutcome.order,
        createdAt: DateTime.now(),
      ),
    );
    final api = FakeVisitApi(latency: Duration.zero)
      ..offline = await store.readSimulation();
    await SyncService(store, api).sync();
    expect(
      (await store.watchToday().first).single.syncStatus,
      SyncStatus.failed,
    );
    await store.close();
    store = SqfliteVisitRepository(fileName: name);
    final restarted = FakeVisitApi(latency: Duration.zero)
      ..offline = await store.readSimulation();
    expect(restarted.offline, isTrue);
    final sync = SyncService(store, restarted);
    await sync.sync();
    expect(restarted.acceptedCount, 0);
    expect((await store.watchToday().first).single.id, 'one');
    await store.saveSimulation(false);
    restarted.offline = await store.readSimulation();
    await sync.sync(force: true);
    await sync.sync(force: true);
    expect(restarted.acceptedCount, 1);
    expect(
      (await store.watchToday().first).single.syncStatus,
      SyncStatus.synced,
    );
  });
}
