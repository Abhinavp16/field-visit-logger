import 'dart:async';

import 'package:field_visit_logger/models/visit.dart';
import 'package:field_visit_logger/data/visit_repository.dart';

class InMemoryVisitRepository implements VisitRepository {
  final _changes = StreamController<void>.broadcast();
  final rows = <String, Visit>{};
  final history = <SyncStatus>[];
  Visit get visit => rows.values.single;
  @override
  Future<void> insert(Visit visit) => update(visit);
  @override
  Future<void> update(Visit visit) async {
    rows[visit.id] = Visit.fromMap(visit.toMap());
    history.add(visit.syncStatus);
    _changes.add(null);
  }

  @override
  Future<List<Visit>> getUnsynced() async =>
      rows.values.where((v) => v.syncStatus != SyncStatus.synced).toList();
  Stream<Iterable<Visit>> _watchRows() => Stream<Iterable<Visit>>.multi((sink) {
    void emit() => sink.add(rows.values.toList());
    final sub = _changes.stream.listen((_) => emit());
    sink.onCancel = sub.cancel;
    emit();
  });

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  Stream<int> watchOlderUnsyncedCount() => _watchRows().map((visits) {
    final start = _today;
    return visits
        .where(
          (v) =>
              v.createdAt.isBefore(start) && v.syncStatus != SyncStatus.synced,
        )
        .length;
  }).distinct();

  @override
  Stream<List<Visit>> watchToday() => _watchRows().map((visits) {
    final start = _today;
    final end = DateTime(start.year, start.month, start.day + 1);
    return visits
        .where((v) => !v.createdAt.isBefore(start) && v.createdAt.isBefore(end))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  });
}
