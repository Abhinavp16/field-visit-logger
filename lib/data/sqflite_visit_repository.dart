import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/visit.dart';
import 'visit_repository.dart';

class SqfliteVisitRepository implements VisitRepository {
  SqfliteVisitRepository({this.fileName = 'visits.db'});
  final String fileName;

  Future<bool> readSimulation() async {
    final rows = await (await _database).query(
      'settings',
      where: 'name = ?',
      whereArgs: ['offline'],
    );
    return rows.isNotEmpty && rows.single['enabled'] == 1;
  }

  Future<void> saveSimulation(bool enabled) async {
    await (await _database).insert('settings', {
      'name': 'offline',
      'enabled': enabled ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> close() async {
    await (await _db)?.close();
    await _changes.close();
  }

  final _changes = StreamController<void>.broadcast();
  Future<Database>? _db;
  Future<Database> get _database => _db ??= _open();
  Future<Database> _open() async {
    try {
      return await openDatabase(
        p.join(await getDatabasesPath(), fileName),
        version: 1,
        onOpen: (db) async {
          await db.execute(
            'CREATE TABLE IF NOT EXISTS settings (name TEXT PRIMARY KEY, enabled INTEGER NOT NULL)',
          );
        },
        onCreate: (db, version) async {
          await db.execute('''CREATE TABLE visits (
 id TEXT PRIMARY KEY, shopName TEXT NOT NULL, outcome TEXT NOT NULL,
 note TEXT, createdAt INTEGER NOT NULL, syncStatus TEXT NOT NULL,
 attempts INTEGER NOT NULL, lastError TEXT, nextRetryAt INTEGER)''');
          await db.execute('CREATE INDEX visit_time ON visits(createdAt)');
        },
      );
    } catch (_) {
      _db = null;
      rethrow;
    }
  }

  @override
  Future<void> insert(Visit visit) async {
    await (await _database).insert('visits', visit.toMap());
    _changes.add(null);
  }

  @override
  Future<void> update(Visit visit) async {
    final changed = await (await _database).update(
      'visits',
      visit.toMap(),
      where: 'id = ?',
      whereArgs: [visit.id],
    );
    if (changed != 1) throw StateError('Visit no longer exists');
    _changes.add(null);
  }

  @override
  Future<List<Visit>> getUnsynced() async {
    final rows = await (await _database).query(
      'visits',
      where: 'syncStatus != ?',
      whereArgs: [SyncStatus.synced.name],
      orderBy: 'createdAt',
    );
    return rows.map(Visit.fromMap).toList();
  }

  @override
  Stream<List<Visit>> watchToday() => _watch(_readToday);

  @override
  Stream<int> watchOlderUnsyncedCount() =>
      _watch(_countOlderUnsynced).distinct();

  Future<int> _countOlderUnsynced() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final result = await (await _database).rawQuery(
      'SELECT COUNT(*) FROM visits WHERE createdAt < ? AND syncStatus != ?',
      [start.millisecondsSinceEpoch, SyncStatus.synced.name],
    );
    return Sqflite.firstIntValue(result)!;
  }

  Stream<T> _watch<T>(Future<T> Function() read) {
    // Subscribe before the initial read so writes during the query are queued.
    return Stream<void>.multi((sink) {
      final sub = _changes.stream.listen(sink.add, onDone: sink.close);
      sink.onCancel = sub.cancel;
      sink.add(null);
    }).asyncMap((_) => read());
  }

  Future<List<Visit>> _readToday() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day + 1);
    final rows = await (await _database).query(
      'visits',
      where: 'createdAt >= ? AND createdAt < ?',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'createdAt DESC, rowid DESC',
    );
    return rows.map(Visit.fromMap).toList();
  }
}
