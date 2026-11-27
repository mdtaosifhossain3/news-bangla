import 'dart:ui';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../core/concurrency/semaphore.dart';
import '../../core/network/app_http_client.dart';
import '../../core/services/local_notifier.dart';
import '../../core/utils/app_logger.dart';
import '../../data/catalog/source_catalog.dart';
import '../../data/datasources/rss_remote_datasource.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/notification_repository_impl.dart';
import '../../data/repositories/preferences_repository_impl.dart';
import '../../domain/entities/article.dart';
import '../../domain/services/new_story_selector.dart';

/// Periodic background job: fetch followed sources, notify about new stories.
///
/// Runs in a separate isolate started by Android WorkManager, so it builds
/// its own minimal dependency graph (no GetX, no UI).
abstract final class NewsCheckScheduler {
  static const _uniqueName = 'newsflutt.news_check';
  static const _taskName = 'news_check';

  static Future<void> initialize() async {
    try {
      await Workmanager().initialize(newsCheckDispatcher);
    } catch (e, s) {
      AppLogger.error('Workmanager init failed', e, s);
    }
  }

  static Future<void> enable() async {
    try {
      await Workmanager().registerPeriodicTask(
        _uniqueName,
        _taskName,
        frequency: const Duration(minutes: 30),
        constraints: Constraints(
          networkType: NetworkType.connected,
          requiresBatteryNotLow: true,
        ),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      );
    } catch (e, s) {
      AppLogger.error('Schedule news check failed', e, s);
    }
  }

  /// Debug aid: run the real worker once, now, in the background isolate.
  static Future<void> runOnceNow() => Workmanager().registerOneOffTask(
    '$_uniqueName.now',
    _taskName,
    existingWorkPolicy: ExistingWorkPolicy.replace,
  );

  static Future<void> disable() async {
    try {
      await Workmanager().cancelByUniqueName(_uniqueName);
    } catch (e) {
      AppLogger.error('Cancel news check failed', e);
    }
  }
}

@pragma('vm:entry-point')
void newsCheckDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    DartPluginRegistrant.ensureInitialized();
    try {
      await NewsCheckJob.run();
    } catch (e, s) {
      AppLogger.error('News check crashed', e, s);
    }
    // Always report success: a failed check simply waits for the next
    // period instead of triggering WorkManager retry/backoff storms.
    return true;
  });
}

abstract final class NewsCheckJob {
  static const _maxIndividual = 3;

  static Future<void> run() async {
    final prefs = PreferencesRepositoryImpl(
      await SharedPreferences.getInstance(),
    );
    await prefs.reload();
    if (!prefs.notificationsEnabled()) return;

    final followed = prefs.followedSourceIds();
    if (followed.isEmpty) return;

    final since = prefs.lastStorySeenAt();
    if (since == null) {
      // First run: start the watermark now instead of flooding old stories.
      await prefs.setLastStorySeenAt(DateTime.now().toUtc());
      return;
    }

    final remote = RssRemoteDataSource(AppHttpClient(maxRetries: 1));
    final gate = Semaphore(3);
    final sources = SourceCatalog.sources.where((s) => followed.contains(s.id));
    final results = await Future.wait(
      sources.map((s) => gate.run(() => remote.fetch(s))),
    );
    final articles = <Article>[for (final r in results) ...?r.valueOrNull];

    const selector = NewStorySelector();
    final fresh = selector.select(
      articles,
      followedSourceIds: followed,
      since: since,
    );
    if (fresh.isEmpty) return;

    // Not closed: sqflite shares one native connection per file across
    // isolates, so closing here could close the foreground app's handle.
    final db = await AppDatabase.open();
    await NotificationRepositoryImpl(db).addAll(fresh);

    for (final a in fresh.take(_maxIndividual)) {
      await LocalNotifier.showStory(a);
    }
    if (fresh.length > 1) await LocalNotifier.showSummary(fresh.length);

    await prefs.setLastStorySeenAt(selector.nextWatermark(fresh, since));
    AppLogger.info('News check: ${fresh.length} new stories');
  }
}
