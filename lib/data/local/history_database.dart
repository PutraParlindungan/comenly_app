import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/summary_result.dart';

/// Persistence contract for locally saved video summaries.
/// Never stores API keys or credentials.
abstract class HistoryRepository {
  Future<List<SummaryResult>> getAll();
  Future<void> upsert(SummaryResult result);
  Future<void> deleteByVideoId(String videoId);
  Future<void> clearAll();
  Future<void> close();
}

/// Lightweight in-memory implementation used by widget tests to avoid disk I/O.
class InMemoryHistoryRepository implements HistoryRepository {
  InMemoryHistoryRepository([List<SummaryResult> initialItems = const []]) {
    for (final item in initialItems) {
      _items[item.videoMetadata.videoId] = item;
    }
  }

  final Map<String, SummaryResult> _items = {};

  @override
  Future<List<SummaryResult>> getAll() async {
    final sorted = _items.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(sorted);
  }

  @override
  Future<void> upsert(SummaryResult result) async {
    _items[result.videoMetadata.videoId] = result;
  }

  @override
  Future<void> deleteByVideoId(String videoId) async {
    _items.remove(videoId);
  }

  @override
  Future<void> clearAll() async {
    _items.clear();
  }

  @override
  Future<void> close() async {}
}

/// Cross-platform SQLite implementation supporting Android (native sqflite)
/// and Windows/Desktop (sqflite_common_ffi).
class HistoryDatabase implements HistoryRepository {
  HistoryDatabase({
    this.factory,
    this.databasePath,
  });

  static const String _databaseFileName = 'comenly_history.db';
  static const int _databaseVersion = 1;
  static const String _tableName = 'summaries';

  static bool _desktopInitialized = false;

  /// Configures sqflite FFI once at startup on Windows/Linux/macOS while
  /// keeping native sqflite on Android.
  static void initializeForDesktop() {
    if (_desktopInitialized || kIsWeb) return;
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      sqflite.databaseFactory = databaseFactoryFfi;
      _desktopInitialized = true;
    }
  }

  final DatabaseFactory? factory;
  final String? databasePath;
  Database? _database;
  Future<Database>? _openingFuture;

  Future<Database> _open() {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return Future.value(existing);
    }

    // Deduplicate concurrent open calls so startup/reload cannot race SQLite.
    final inFlight = _openingFuture;
    if (inFlight != null) {
      return inFlight;
    }

    final future = _openInternal();
    _openingFuture = future;
    return future;
  }

  Future<Database> _openInternal() async {
    try {
      final activeFactory = factory ?? sqflite.databaseFactory;
      final dbPath = databasePath ??
          p.join(await activeFactory.getDatabasesPath(), _databaseFileName);

      final db = await activeFactory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: _databaseVersion,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE $_tableName (
                video_id TEXT PRIMARY KEY,
                title TEXT NOT NULL,
                channel_name TEXT NOT NULL,
                dominant_sentiment TEXT NOT NULL,
                created_at INTEGER NOT NULL,
                result_json TEXT NOT NULL
              )
            ''');
            await db.execute('''
              CREATE INDEX idx_summaries_created_at
              ON $_tableName (created_at DESC)
            ''');
          },
          onUpgrade: (db, oldVersion, newVersion) async {
            // Reserved for future schema migrations (e.g. multi-platform columns).
          },
        ),
      );

      _database = db;
      return db;
    } finally {
      _openingFuture = null;
    }
  }

  @override
  Future<List<SummaryResult>> getAll() async {
    final db = await _open();
    final rows = await db.query(
      _tableName,
      orderBy: 'created_at DESC',
    );

    final results = <SummaryResult>[];
    for (final row in rows) {
      final rawJson = row['result_json'];
      if (rawJson is! String || rawJson.isEmpty) continue;
      try {
        final decoded = jsonDecode(rawJson);
        if (decoded is Map) {
          results.add(
            SummaryResult.fromJson(Map<String, dynamic>.from(decoded)),
          );
        }
      } catch (_) {
        // Skip malformed or schema-corrupted rows instead of breaking the whole history screen.
      }
    }
    return List.unmodifiable(results);
  }

  @override
  Future<void> upsert(SummaryResult result) async {
    final db = await _open();
    await db.insert(
      _tableName,
      {
        'video_id': result.videoMetadata.videoId,
        'title': result.videoMetadata.title,
        'channel_name': result.videoMetadata.channelName,
        'dominant_sentiment': result.sentiment.dominantLabel,
        'created_at': result.createdAt.millisecondsSinceEpoch,
        'result_json': jsonEncode(result.toJson()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteByVideoId(String videoId) async {
    final db = await _open();
    await db.delete(
      _tableName,
      where: 'video_id = ?',
      whereArgs: [videoId],
    );
  }

  @override
  Future<void> clearAll() async {
    final db = await _open();
    await db.delete(_tableName);
  }

  @override
  Future<void> close() async {
    final pending = _openingFuture;
    _openingFuture = null;
    if (pending != null) {
      try {
        await pending;
      } catch (_) {
        // Ignore open error during shutdown.
      }
    }

    final db = _database;
    _database = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
