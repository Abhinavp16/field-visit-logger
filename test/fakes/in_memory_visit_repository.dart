import 'package:field_visit_logger/models/visit.dart';
import 'package:field_visit_logger/data/visit_repository.dart';

class InMemoryVisitRepository implements VisitRepository {
  final rows = <String, Visit>{};
  final history = <SyncStatus>[];
  Visit get visit => rows.values.single;
  @override
  Future<void> insert(Visit visit) => update(visit);
  @override
  Future<void> update(Visit visit) async {
    rows[visit.id] = Visit.fromMap(visit.toMap());
    history.add(visit.syncStatus);
  }

  @override
  Future<List<Visit>> getUnsynced() async =>
      rows.values.where((v) => v.syncStatus != SyncStatus.synced).toList();
  @override
  Stream<List<Visit>> watchToday() => throw UnsupportedError('Sync-only fake');
}
