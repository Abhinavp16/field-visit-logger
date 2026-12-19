import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/visit_repository.dart';
import 'data/sqflite_visit_repository.dart';
import 'models/visit.dart';
import 'sync/sync_service.dart';
import 'sync/visit_api.dart';

final storageProvider = Provider((ref) {
  final repository = SqfliteVisitRepository();
  ref.onDispose(repository.close);
  return repository;
});
final repositoryProvider = Provider<VisitRepository>(
  (ref) => ref.watch(storageProvider),
);
final apiProvider = Provider((ref) => FakeVisitApi());
final syncProvider = Provider(
  (ref) => SyncService(ref.watch(repositoryProvider), ref.watch(apiProvider)),
);
final todayProvider = StreamProvider<List<Visit>>(
  (ref) => ref.watch(repositoryProvider).watchToday(),
);

final olderUnsyncedCountProvider = StreamProvider<int>(
  (ref) => ref.watch(repositoryProvider).watchOlderUnsyncedCount(),
);
