import 'package:sqflite/sqflite.dart';

import '../../domain/entities/article.dart';
import 'app_database.dart';
import 'article_codec.dart';

/// Offline cache of the last successful fetch per source.
class ArticleCacheDataSource {
  ArticleCacheDataSource(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;

  static const _maxAge = Duration(days: 3);

  Future<List<Article>> loadAll({int limit = 900}) async {
    final rows = await _db.query(
      'article_cache',
      columns: ['json'],
      orderBy: 'published_at DESC',
      limit: limit,
    );
    return ArticleCodec.decodeAll(
      rows.map((r) => r['json']! as String).toList(),
    );
  }

  /// Replaces one source's cached items atomically and prunes stale rows.
  Future<void> replaceSource(String sourceId, List<Article> articles) async {
    final encoded = await ArticleCodec.encodeAll(articles);
    final cutoff = DateTime.now().subtract(_maxAge).millisecondsSinceEpoch;
    await _db.transaction((txn) async {
      final batch = txn.batch()
        ..delete('article_cache', where: 'source_id = ?', whereArgs: [sourceId])
        ..delete(
          'article_cache',
          where: 'published_at IS NOT NULL AND published_at < ?',
          whereArgs: [cutoff],
        );
      for (var i = 0; i < articles.length; i++) {
        batch.insert('article_cache', {
          'id': articles[i].id,
          'source_id': sourceId,
          'published_at': articles[i].publishedAt?.millisecondsSinceEpoch,
          'json': encoded[i],
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  /// Resolved OG images: `''` means "looked, found nothing" (don't retry).
  Future<String?> resolvedImage(String articleId) async {
    final rows = await _db.query(
      'resolved_images',
      columns: ['url'],
      where: 'article_id = ?',
      whereArgs: [articleId],
    );
    if (rows.isEmpty) return null;
    return rows.first['url'] as String? ?? '';
  }

  Future<void> saveResolvedImage(String articleId, String? url) => _db.insert(
    'resolved_images',
    {'article_id': articleId, 'url': url ?? ''},
    conflictAlgorithm: ConflictAlgorithm.replace,
  );
}
