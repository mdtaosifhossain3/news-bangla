import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/network/app_http_client.dart';
import '../core/services/speech_service.dart';
import '../data/catalog/source_catalog.dart';
import '../data/datasources/og_image_resolver.dart';
import '../data/datasources/rss_remote_datasource.dart';
import '../data/local/app_database.dart';
import '../data/local/article_cache_datasource.dart';
import '../data/repositories/library_repository_impl.dart';
import '../data/repositories/news_repository_impl.dart';
import '../data/repositories/notification_repository_impl.dart';
import '../data/repositories/preferences_repository_impl.dart';
import '../domain/repositories/library_repository.dart';
import '../domain/repositories/news_repository.dart';
import '../domain/repositories/notification_repository.dart';
import '../domain/repositories/preferences_repository.dart';
import '../domain/repositories/source_repository.dart';
import '../presentation/controllers/feed_controller.dart';
import '../presentation/controllers/library_controller.dart';
import '../presentation/controllers/notification_controller.dart';
import '../presentation/controllers/preferences_controller.dart';

/// Composition root: the only place that knows concrete implementations.
/// Everything else depends on the domain interfaces (DIP).
abstract final class Dependencies {
  static Future<void> init() async {
    final results = await Future.wait([
      SharedPreferences.getInstance(),
      AppDatabase.open(),
    ]);
    final prefs = results[0] as SharedPreferences;
    final db = results[1] as AppDatabase;

    final http = AppHttpClient();
    final settings = PreferencesRepositoryImpl(prefs);
    final library = LibraryRepositoryImpl(db);
    // Fire-and-forget; bookmarks reload once it completes.
    final migration = library.migrateLegacyBookmarks();

    Get
      ..put<SourceRepository>(const SourceCatalog(), permanent: true)
      ..put<PreferencesRepository>(settings, permanent: true)
      ..put<NotificationPreferences>(settings, permanent: true)
      ..put<NotificationRepository>(
        NotificationRepositoryImpl(db),
        permanent: true,
      )
      ..put<LibraryRepository>(library, permanent: true)
      ..put<NewsRepository>(
        NewsRepositoryImpl(
          remote: RssRemoteDataSource(http),
          cache: ArticleCacheDataSource(db),
          ogResolver: OgImageResolver(http),
        ),
        permanent: true,
      )
      ..put(SpeechService(), permanent: true);

    final prefsController = Get.put(
      PreferencesController(Get.find()),
      permanent: true,
    );
    final libraryController = Get.put(
      LibraryController(Get.find()),
      permanent: true,
    );
    migration.then((_) => libraryController.reload());

    final feed = Get.put(
      FeedController(
        news: Get.find(),
        sources: Get.find(),
        prefs: prefsController,
      ),
      permanent: true,
    );

    Get.put(
      NotificationController(
        inbox: Get.find(),
        settings: Get.find(),
        feed: feed,
        prefs: prefsController,
      ),
      permanent: true,
    );
  }
}
