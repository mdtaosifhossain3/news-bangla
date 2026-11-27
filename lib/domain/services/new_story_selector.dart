import '../entities/article.dart';

/// Domain rule for "what counts as a new story worth notifying about":
/// from a followed source, published after the watermark, not in the
/// future, deduplicated, newest first, capped. Pure — shared by the
/// background worker and the foreground refresh so both behave identically.
class NewStorySelector {
  const NewStorySelector();

  List<Article> select(
    Iterable<Article> articles, {
    required Set<String> followedSourceIds,
    required DateTime since,
    DateTime? now,
    int max = 20,
  }) {
    final limit = (now ?? DateTime.now()).toUtc().add(
      const Duration(minutes: 5),
    );
    final seen = <String>{};
    final fresh = articles.where((a) {
      final t = a.publishedAt;
      return followedSourceIds.contains(a.sourceId) &&
          t != null &&
          t.isAfter(since) &&
          t.isBefore(limit) &&
          seen.add(a.id);
    }).toList()..sort((a, b) => b.publishedAt!.compareTo(a.publishedAt!));
    return fresh.take(max).toList();
  }

  /// The watermark to store after processing [stories].
  DateTime nextWatermark(List<Article> stories, DateTime previous) {
    var latest = previous;
    for (final s in stories) {
      if (s.publishedAt != null && s.publishedAt!.isAfter(latest)) {
        latest = s.publishedAt!;
      }
    }
    return latest;
  }
}
