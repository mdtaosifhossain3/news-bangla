import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../core/utils/app_logger.dart';
import '../../domain/entities/article.dart';
import '../../domain/repositories/library_repository.dart';
import '../../domain/services/category_classifier.dart';
import '../datasources/rss_parser.dart';
import '../local/app_database.dart';
import '../local/article_codec.dart';

class LibraryRepositoryImpl implements LibraryRepository {
  LibraryRepositoryImpl(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;

  static const _historyCap = 300;

  @override
  Future<List<Article>> bookmarks() async {
    final rows = await _db.query(
      'bookmarks',
      columns: ['json'],
      orderBy: 'saved_at DESC',
    );
    return ArticleCodec.decodeAll(
      rows.map((r) => r['json']! as String).toList(),
    );
  }

  @override
  Future<Set<String>> bookmarkIds() async {
    final rows = await _db.query('bookmarks', columns: ['id']);
    return rows.map((r) => r['id']! as String).toSet();
  }

  @override
  Future<void> addBookmark(Article article) => _db.insert('bookmarks', {
    'id': article.id,
    'saved_at': DateTime.now().millisecondsSinceEpoch,
    'json': jsonEncode(article.toJson()),
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<void> removeBookmark(String articleId) =>
      _db.delete('bookmarks', where: 'id = ?', whereArgs: [articleId]);

  @override
  Future<List<Article>> history({int limit = 200}) async {
    final rows = await _db.query(
      'history',
      columns: ['json'],
      orderBy: 'read_at DESC',
      limit: limit,
    );
    return ArticleCodec.decodeAll(
      rows.map((r) => r['json']! as String).toList(),
    );
  }

  @override
  Future<void> recordRead(Article article) async {
    // History doesn't need the full body; keep rows small.
    final light = Article(
      id: article.id,
      title: article.title,
      url: article.url,
      sourceId: article.sourceId,
      sourceName: article.sourceName,
      category: article.category,
      summary: article.summary,
      imageUrl: article.imageUrl,
      publishedAt: article.publishedAt,
      author: article.author,
    );
    await _db.insert('history', {
      'id': article.id,
      'read_at': DateTime.now().millisecondsSinceEpoch,
      'json': jsonEncode(light.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await _db.execute(
      'DELETE FROM history WHERE id NOT IN '
      '(SELECT id FROM history ORDER BY read_at DESC LIMIT $_historyCap)',
    );
  }

  @override
  Future<void> clearHistory() => _db.delete('history');

  /// One-time import of bookmarks saved by the previous app version.
  Future<void> migrateLegacyBookmarks() async {
    final path = await AppDatabase.legacyBookmarksPath();
    if (path == null) return;
    try {
      final legacy = await openDatabase(path, readOnly: true);
      final rows = await legacy.query('bookmarks');
      await legacy.close();
      const classifier = CategoryClassifier();
      for (final r in rows) {
        final url = r['url'] as String?;
        final title = r['title'] as String?;
        if (url == null || url.isEmpty || title == null) continue;
        final canonical = RssParser.canonicalUrl(url);
        await addBookmark(
          Article(
            id: RssParser.articleIdFor(canonical),
            title: title,
            url: canonical,
            sourceId: '',
            sourceName: r['sourceName'] as String? ?? '',
            category: classifier.classify(url: canonical),
            summary: r['description'] as String? ?? '',
            contentHtml: r['content'] as String?,
            imageUrl: r['urlToImage'] as String?,
            publishedAt: DateTime.tryParse(r['publishedAt'] as String? ?? ''),
            author: r['author'] as String?,
          ),
        );
      }
      await AppDatabase.deleteLegacy(path);
      AppLogger.info('Migrated ${rows.length} legacy bookmarks');
    } catch (e, s) {
      AppLogger.error('Legacy bookmark migration failed', e, s);
    }
  }
}
