import 'dart:async';

import '../../core/concurrency/semaphore.dart';
import '../../core/error/result.dart';
import '../../core/utils/app_logger.dart';
import '../../domain/entities/article.dart';
import '../../domain/entities/news_source.dart';
import '../../domain/repositories/news_repository.dart';
import '../datasources/og_image_resolver.dart';
import '../datasources/rss_remote_datasource.dart';
import '../local/article_cache_datasource.dart';

class NewsRepositoryImpl implements NewsRepository {
  NewsRepositoryImpl({
    required RssRemoteDataSource remote,
    required ArticleCacheDataSource cache,
    required OgImageResolver ogResolver,
    int maxParallelFeeds = 4,
  }) : _remote = remote,
       _cache = cache,
       _og = ogResolver,
       _feedGate = Semaphore(maxParallelFeeds);

  final RssRemoteDataSource _remote;
  final ArticleCacheDataSource _cache;
  final OgImageResolver _og;

  /// At most N feeds download at once — parallel, but never all 14 together.
  final Semaphore _feedGate;

  @override
  Future<List<Article>> loadCached() async {
    try {
      return await _cache.loadAll();
    } catch (e, s) {
      AppLogger.error('Cache read failed', e, s);
      return const [];
    }
  }

  @override
  Stream<SourceLoadResult> fetch(List<NewsSource> sources) {
    if (sources.isEmpty) return const Stream.empty();
    // Stream.fromFutures emits in *completion* order: fast feeds show first.
    return Stream.fromFutures(sources.map(_fetchOne));
  }

  Future<SourceLoadResult> _fetchOne(NewsSource source) async {
    final result = await _feedGate.run(() => _remote.fetch(source));
    switch (result) {
      case Ok(value: final fetched):
        final articles = _recentOnly(fetched);
        if (articles.isNotEmpty) {
          unawaited(
            _cache
                .replaceSource(source.id, articles)
                .catchError(
                  (Object e) => AppLogger.error('Cache write ${source.id}', e),
                ),
          );
        }
        return SourceLoaded(source, articles);
      case Err(:final failure):
        return SourceFailed(source, failure);
    }
  }

  /// Play News policy: never show stories older than ~3 months, even if a
  /// publisher's feed still lists them.
  static const maxArticleAge = Duration(days: 90);

  static List<Article> _recentOnly(List<Article> items) {
    final cutoff = DateTime.now().subtract(maxArticleAge);
    return items
        .where((a) => a.publishedAt == null || a.publishedAt!.isAfter(cutoff))
        .toList();
  }

  @override
  Future<String?> resolveImage(Article article) async {
    try {
      final known = await _cache.resolvedImage(article.id);
      if (known != null) return known.isEmpty ? null : known;
      final url = await _og.resolve(article.url);
      await _cache.saveResolvedImage(article.id, url);
      return url;
    } catch (e) {
      AppLogger.error('resolveImage ${article.id}', e);
      return null;
    }
  }
}
