import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/utils/app_logger.dart';

/// Single SQLite database for all local content.
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const _name = 'khobor.db';

  /// v1: cache, bookmarks, history, resolved_images. v2: + notifications.
  static const _version = 2;

  static const _createNotifications = '''
    CREATE TABLE IF NOT EXISTS notifications(
      id TEXT PRIMARY KEY,
      received_at INTEGER NOT NULL,
      read INTEGER NOT NULL DEFAULT 0,
      json TEXT NOT NULL
    )''';

  static Future<AppDatabase> open() async {
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      p.join(dir, _name),
      version: _version,
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) await db.execute(_createNotifications);
      },
      onCreate: (db, _) async {
        await db.execute(_createNotifications);
        final batch = db.batch()
          ..execute('''
            CREATE TABLE article_cache(
              id TEXT PRIMARY KEY,
              source_id TEXT NOT NULL,
              published_at INTEGER,
              json TEXT NOT NULL
            )''')
          ..execute('CREATE INDEX idx_cache_source ON article_cache(source_id)')
          ..execute('''
            CREATE TABLE bookmarks(
              id TEXT PRIMARY KEY,
              saved_at INTEGER NOT NULL,
              json TEXT NOT NULL
            )''')
          ..execute('''
            CREATE TABLE history(
              id TEXT PRIMARY KEY,
              read_at INTEGER NOT NULL,
              json TEXT NOT NULL
            )''')
          ..execute('''
            CREATE TABLE resolved_images(
              article_id TEXT PRIMARY KEY,
              url TEXT
            )''');
        await batch.commit(noResult: true);
      },
    );
    return AppDatabase._(db);
  }

  /// Path of the pre-rebuild bookmarks database (migrated once, then deleted).
  static Future<String?> legacyBookmarksPath() async {
    final path = p.join(await getDatabasesPath(), 'bookmarks.db');
    return File(path).existsSync() ? path : null;
  }

  static Future<void> deleteLegacy(String path) async {
    try {
      await deleteDatabase(path);
    } catch (e) {
      AppLogger.error('Could not delete legacy DB', e);
    }
  }
}
