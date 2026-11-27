import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../domain/entities/article.dart';
import '../../domain/entities/news_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../local/app_database.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;

  static const _keep = 200;
  static const _maxAge = Duration(days: 7);

  @override
  Future<List<NewsNotification>> inbox({int limit = 150}) async {
    final rows = await _db.query(
      'notifications',
      orderBy: 'received_at DESC',
      limit: limit,
    );
    final out = <NewsNotification>[];
    for (final r in rows) {
      try {
        final article = Article.tryFromJson(
          (jsonDecode(r['json']! as String) as Map).cast<String, Object?>(),
        );
        if (article == null) continue;
        out.add(
          NewsNotification(
            article: article,
            receivedAt: DateTime.fromMillisecondsSinceEpoch(
              r['received_at']! as int,
              isUtc: true,
            ),
            read: (r['read'] as int? ?? 0) == 1,
          ),
        );
      } catch (_) {
        // Skip a corrupt row rather than failing the whole inbox.
      }
    }
    return out;
  }

  @override
  Future<int> unreadCount() async {
    final r = await _db.rawQuery(
      'SELECT COUNT(*) AS c FROM notifications WHERE read = 0',
    );
    return Sqflite.firstIntValue(r) ?? 0;
  }

  @override
  Future<void> addAll(List<Article> articles) async {
    if (articles.isEmpty) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final cutoff = DateTime.now().subtract(_maxAge).millisecondsSinceEpoch;
    await _db.transaction((txn) async {
      final batch = txn.batch();
      for (final a in articles) {
        // Notification rows don't need the full HTML body.
        final light = Article(
          id: a.id,
          title: a.title,
          url: a.url,
          sourceId: a.sourceId,
          sourceName: a.sourceName,
          category: a.category,
          summary: a.summary,
          imageUrl: a.imageUrl,
          publishedAt: a.publishedAt,
          author: a.author,
        );
        batch.insert('notifications', {
          'id': a.id,
          'received_at': now,
          'read': 0,
          'json': jsonEncode(light.toJson()),
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      batch
        ..delete('notifications', where: 'received_at < ?', whereArgs: [cutoff])
        ..execute(
          'DELETE FROM notifications WHERE id NOT IN '
          '(SELECT id FROM notifications ORDER BY received_at DESC LIMIT $_keep)',
        );
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<void> markRead(String articleId) => _db.update(
    'notifications',
    {'read': 1},
    where: 'id = ?',
    whereArgs: [articleId],
  );

  @override
  Future<void> markAllRead() =>
      _db.update('notifications', {'read': 1}, where: 'read = 0');

  @override
  Future<void> clear() => _db.delete('notifications');
}
