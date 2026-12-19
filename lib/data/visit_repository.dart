import '../models/visit.dart';

abstract interface class VisitRepository {
  Future<void> insert(Visit visit);
  Stream<List<Visit>> watchToday();
  Stream<int> watchOlderUnsyncedCount();
  Future<List<Visit>> getUnsynced();
  Future<void> update(Visit visit);
}
