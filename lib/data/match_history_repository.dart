import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../core/constants.dart';
import 'match_record.dart';

/// Persistence contract for Battleship match history (SQLite on native,
/// in-memory fallback on Web and lightweight widget tests).
abstract class MatchHistoryRepository {
  Future<int> insertMatch(MatchRecord record);
  Future<List<MatchRecord>> getMatches({GameMode? modeFilter});
  Future<void> deleteMatch(int id);
  Future<void> clearAll();
  Future<void> close();
}

/// Embedded SQLite implementation supporting Android, iOS, Windows, macOS, Linux.
class SqliteMatchHistoryRepository implements MatchHistoryRepository {
  static const String _tableName = 'match_history';
  static const String _dbFileName = 'battleship_logbook.db';

  final DatabaseFactory _factory;
  final String? overridePath;
  Database? _db;

  SqliteMatchHistoryRepository({
    DatabaseFactory? factory,
    this.overridePath,
  }) : _factory = factory ?? databaseFactory;

  /// Creates an isolated in-memory SQLite database via FFI for unit tests.
  factory SqliteMatchHistoryRepository.forTesting(DatabaseFactory ffiFactory) {
    return SqliteMatchHistoryRepository(
      factory: ffiFactory,
      overridePath: inMemoryDatabasePath,
    );
  }

  Future<Database> _openDb() async {
    if (_db != null && _db!.isOpen) return _db!;

    final String dbPath;
    if (overridePath != null) {
      dbPath = overridePath!;
    } else {
      final dir = await getApplicationSupportDirectory();
      dbPath = p.join(dir.path, _dbFileName);
    }

    _db = await _factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $_tableName (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              played_at TEXT NOT NULL,
              mode TEXT NOT NULL,
              board_size INTEGER NOT NULL,
              map_theme_id TEXT NOT NULL,
              map_theme_name TEXT NOT NULL,
              winner TEXT NOT NULL,
              player_shots INTEGER NOT NULL,
              player_hits INTEGER NOT NULL,
              duration_seconds INTEGER NOT NULL
            )
          ''');
        },
      ),
    );
    return _db!;
  }

  @override
  Future<int> insertMatch(MatchRecord record) async {
    final db = await _openDb();
    return db.insert(_tableName, record.toMap());
  }

  @override
  Future<List<MatchRecord>> getMatches({GameMode? modeFilter}) async {
    final db = await _openDb();
    String? where;
    List<Object?>? whereArgs;
    if (modeFilter != null) {
      where = 'mode = ?';
      whereArgs = [modeFilter == GameMode.localPvp ? 'local_pvp' : 'vs_bot'];
    }
    final rows = await db.query(
      _tableName,
      where: where,
      whereArgs: whereArgs,
      orderBy: 'played_at DESC, id DESC',
    );
    return rows.map(MatchRecord.fromMap).toList();
  }

  @override
  Future<void> deleteMatch(int id) async {
    final db = await _openDb();
    await db.delete(_tableName, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> clearAll() async {
    final db = await _openDb();
    await db.delete(_tableName);
  }

  @override
  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}

/// Safe fallback repository for Web and fast widget tests.
class InMemoryMatchHistoryRepository implements MatchHistoryRepository {
  final List<MatchRecord> _records = [];
  int _nextId = 1;

  InMemoryMatchHistoryRepository([List<MatchRecord>? seed]) {
    if (seed != null) {
      for (final r in seed) {
        final assignedId = r.id ?? _nextId++;
        if (assignedId >= _nextId) _nextId = assignedId + 1;
        _records.add(
          MatchRecord(
            id: assignedId,
            playedAt: r.playedAt,
            mode: r.mode,
            boardSize: r.boardSize,
            mapThemeId: r.mapThemeId,
            mapThemeName: r.mapThemeName,
            winner: r.winner,
            playerShots: r.playerShots,
            playerHits: r.playerHits,
            durationSeconds: r.durationSeconds,
          ),
        );
      }
    }
  }

  @override
  Future<int> insertMatch(MatchRecord record) async {
    final id = record.id ?? _nextId++;
    if (id >= _nextId) _nextId = id + 1;
    _records.add(
      MatchRecord(
        id: id,
        playedAt: record.playedAt,
        mode: record.mode,
        boardSize: record.boardSize,
        mapThemeId: record.mapThemeId,
        mapThemeName: record.mapThemeName,
        winner: record.winner,
        playerShots: record.playerShots,
        playerHits: record.playerHits,
        durationSeconds: record.durationSeconds,
      ),
    );
    return id;
  }

  @override
  Future<List<MatchRecord>> getMatches({GameMode? modeFilter}) async {
    final filtered = modeFilter == null
        ? List<MatchRecord>.from(_records)
        : _records.where((r) => r.mode == modeFilter).toList();
    filtered.sort((a, b) {
      final cmp = b.playedAt.compareTo(a.playedAt);
      if (cmp != 0) return cmp;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
    return filtered;
  }

  @override
  Future<void> deleteMatch(int id) async {
    _records.removeWhere((r) => r.id == id);
  }

  @override
  Future<void> clearAll() async {
    _records.clear();
  }

  @override
  Future<void> close() async {}
}

bool _ffiInitialized = false;

/// Creates the platform-appropriate repository:
/// - Web: [InMemoryMatchHistoryRepository]
/// - Desktop (Windows/macOS/Linux): [SqliteMatchHistoryRepository] via FFI
/// - Mobile (Android/iOS): [SqliteMatchHistoryRepository] via sqflite
MatchHistoryRepository createDefaultMatchHistoryRepository() {
  if (kIsWeb) {
    return InMemoryMatchHistoryRepository();
  }
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    if (!_ffiInitialized) {
      sqfliteFfiInit();
      _ffiInitialized = true;
    }
    return SqliteMatchHistoryRepository(factory: databaseFactoryFfi);
  }
  return SqliteMatchHistoryRepository();
}
