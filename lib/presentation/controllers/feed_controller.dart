import 'dart:async';

import 'package:get/get.dart';

import '../../core/error/failure.dart';
import '../../domain/entities/article.dart';
import '../../domain/entities/news_category.dart';
import '../../domain/entities/news_source.dart';
import '../../domain/repositories/news_repository.dart';
import '../../domain/repositories/source_repository.dart';
import 'preferences_controller.dart';

enum SourceStatus { idle, loading, loaded, failed }

/// Application state for the news feed.
///
/// Loading strategy (keeps the UI responsive):
/// 1. Show the offline cache instantly.
/// 2. Fetch followed + tier-1 sources first (max 4 in parallel), then the rest.
/// 3. Each source merges in as soon as it finishes, but UI updates are
///    coalesced (every ~300 ms) so 14 sources don't cause 14 full rebuilds.
class FeedController extends GetxController {
  FeedController({
    required NewsRepository news,
    required SourceRepository sources,
    required PreferencesController prefs,
  }) : _news = news,
       _sources = sources,
       _prefs = prefs;

  final NewsRepository _news;
  final SourceRepository _sources;
  final PreferencesController _prefs;

  /// All articles, newest first, deduplicated by id.
  final RxList<Article> articles = <Article>[].obs;
  final RxMap<String, SourceStatus> sourceStatus = <String, SourceStatus>{}.obs;
  final RxBool isRefreshing = false.obs;
  final RxBool initialLoadDone = false.obs;

  /// Set when *every* source failed (e.g. offline) — shown as an error state.
  final Rxn<Failure> blockingError = Rxn<Failure>();

  final Map<String, Failure> sourceErrors = {};
  final Map<String, List<Article>> _bySource = {};
  final Map<String, String?> _resolvedImages = {};
  final Map<String, Future<String?>> _imageLookups = {};
  Completer<void>? _refreshing;
  Timer? _flushTimer;

  List<NewsSource> get allSources => _sources.all();
  NewsSource? sourceById(String id) => _sources.byId(id);

  @override
  void onInit() {
    super.onInit();
    _bootstrap();
  }

  @override
  void onClose() {
    _flushTimer?.cancel();
    super.onClose();
  }

  Future<void> _bootstrap() async {
    final cached = await _news.loadCached();
    if (cached.isNotEmpty) {
      for (final a in cached) {
        (_bySource[a.sourceId] ??= []).add(a);
      }
      _flush();
    }
    await reload();
  }

  /// Pull-to-refresh entry point. Concurrent calls share one refresh.
  Future<void> reload() {
    final running = _refreshing;
    if (running != null) return running.future;
    final completer = _refreshing = Completer<void>();
    _runRefresh().whenComplete(() {
      _refreshing = null;
      completer.complete();
    });
    return completer.future;
  }

  Future<void> _runRefresh() async {
    isRefreshing.value = true;
    blockingError.value = null;
    sourceErrors.clear();

    final followed = _prefs.followed;
    final all = _sources.all();
    final first = all
        .where((s) => s.tier == 1 || followed.contains(s.id))
        .toList();
    final rest = all.where((s) => !first.contains(s)).toList();

    for (final s in all) {
      sourceStatus[s.id] = SourceStatus.loading;
    }

    var successes = 0;
    Future<void> runBatch(List<NewsSource> batch) async {
      await for (final result in _news.fetch(batch)) {
        switch (result) {
          case SourceLoaded(:final source, articles: final items):
            successes++;
            _bySource[source.id] = items;
            sourceStatus[source.id] = SourceStatus.loaded;
          case SourceFailed(:final source, :final failure):
            sourceErrors[source.id] = failure;
            sourceStatus[source.id] = SourceStatus.failed;
        }
        _scheduleFlush();
      }
    }

    await runBatch(first);
    _flush(); // first batch visible before the long tail starts
    initialLoadDone.value = true;
    await runBatch(rest);
    _flush();

    if (successes == 0 && articles.isEmpty) {
      blockingError.value =
          sourceErrors.values.firstOrNull ?? const NetworkFailure();
    }
    isRefreshing.value = false;
  }

  void _scheduleFlush() {
    _flushTimer ??= Timer(const Duration(milliseconds: 300), _flush);
  }

  void _flush() {
    _flushTimer?.cancel();
    _flushTimer = null;
    final seen = <String>{};
    final merged = <Article>[
      for (final list in _bySource.values)
        for (final a in list)
          if (seen.add(a.id)) a,
    ]..sort(_newestFirst);
    articles.assignAll(merged);
  }

  static int _newestFirst(Article a, Article b) {
    final da = a.publishedAt, db = b.publishedAt;
    if (da == null && db == null) return 0;
    if (da == null) return 1;
    if (db == null) return -1;
    return db.compareTo(da);
  }

  // ── Queries ────────────────────────────────────────────────────────────

  List<Article> byCategory(NewsCategory c) =>
      articles.where((a) => a.category == c).toList();

  List<Article> bySource(String sourceId) =>
      articles.where((a) => a.sourceId == sourceId).toList();

  List<Article> fromSources(Set<String> ids) =>
      articles.where((a) => ids.contains(a.sourceId)).toList();

  /// Recent stories with pictures, interleaved across sources so one portal
  /// doesn't dominate the carousel.
  List<Article> trending({int count = 8}) {
    final cutoff = DateTime.now().toUtc().subtract(const Duration(hours: 12));
    final buckets = <String, List<Article>>{};
    for (final a in articles) {
      if (!a.hasImage) continue;
      if (a.publishedAt != null && a.publishedAt!.isBefore(cutoff)) continue;
      (buckets[a.sourceId] ??= []).add(a);
    }
    final out = <Article>[];
    var round = 0;
    while (out.length < count && buckets.values.any((b) => b.length > round)) {
      for (final b in buckets.values) {
        if (b.length > round && out.length < count) out.add(b[round]);
      }
      round++;
    }
    return out;
  }

  /// Categories that currently have content, most populated first.
  List<NewsCategory> activeCategories() {
    final counts = <NewsCategory, int>{};
    for (final a in articles) {
      counts[a.category] = (counts[a.category] ?? 0) + 1;
    }
    return (counts.keys.toList()
          ..remove(NewsCategory.others)
          ..sort((a, b) => counts[b]!.compareTo(counts[a]!)))
        .toList();
  }

  int countForSource(String id) => _bySource[id]?.length ?? 0;
  int countForCategory(NewsCategory c) =>
      articles.where((a) => a.category == c).length;

  List<Article> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final terms = q.split(RegExp(r'\s+'));
    return articles.where((a) {
      final hay = '${a.title} ${a.summary} ${a.sourceName} ${a.tags.join(' ')}'
          .toLowerCase();
      return terms.every(hay.contains);
    }).toList();
  }

  Article? byId(String id) => articles.firstWhereOrNull((a) => a.id == id);

  // ── Images ─────────────────────────────────────────────────────────────

  /// Synchronous lookup for already-resolved fallback images.
  String? knownImage(Article a) =>
      a.hasImage ? a.imageUrl : _resolvedImages[a.id];

  /// Lazily finds an image for a card that is actually on screen.
  Future<String?> resolveImage(Article a) {
    if (a.hasImage) return Future.value(a.imageUrl);
    if (_resolvedImages.containsKey(a.id)) {
      return Future.value(_resolvedImages[a.id]);
    }
    return _imageLookups.putIfAbsent(a.id, () async {
      final url = await _news.resolveImage(a);
      _resolvedImages[a.id] = url;
      _imageLookups.remove(a.id);
      return url;
    });
  }
}
