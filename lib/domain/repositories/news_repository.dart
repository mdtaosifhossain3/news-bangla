import '../../core/error/failure.dart';
import '../entities/article.dart';
import '../entities/news_source.dart';

/// Outcome of loading one source; emitted as soon as that source finishes so
/// the UI fills in progressively instead of waiting for the slowest portal.
sealed class SourceLoadResult {
  const SourceLoadResult(this.source);
  final NewsSource source;
}

class SourceLoaded extends SourceLoadResult {
  const SourceLoaded(super.source, this.articles);
  final List<Article> articles;
}

class SourceFailed extends SourceLoadResult {
  const SourceFailed(super.source, this.failure);
  final Failure failure;
}

abstract interface class NewsRepository {
  /// Articles persisted from the last successful fetch (instant startup/offline).
  Future<List<Article>> loadCached();

  /// Fetches [sources] in parallel (bounded concurrency), yielding each result
  /// the moment it is ready. Successful results are cached.
  Stream<SourceLoadResult> fetch(List<NewsSource> sources);

  /// Finds an image for an article whose feed item had none (OG image scrape).
  /// Bounded and cached; returns null when nothing usable exists.
  Future<String?> resolveImage(Article article);
}
