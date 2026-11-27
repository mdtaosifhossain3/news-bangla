import 'package:get/get.dart';

import '../../domain/entities/article.dart';
import '../../domain/entities/news_category.dart';
import '../controllers/library_controller.dart';
import '../pages/article/article_page.dart';
import '../pages/category/category_page.dart';
import '../pages/contact/contact_page.dart';
import '../pages/library/history_page.dart';
import '../pages/notifications/notifications_page.dart';
import '../pages/search/search_page.dart';
import '../pages/source/manage_sources_page.dart';
import '../pages/source/source_page.dart';

/// Central navigation so widgets don't import each other's pages.
abstract final class AppNav {
  static void openArticle(Article article) {
    Get.find<LibraryController>().recordRead(article);
    Get.to<void>(() => ArticlePage(article: article), preventDuplicates: false);
  }

  static void openSource(String sourceId) {
    if (sourceId.isEmpty) return;
    Get.to<void>(
      () => SourcePage(sourceId: sourceId),
      preventDuplicates: false,
    );
  }

  static void openCategory(NewsCategory c) =>
      Get.to<void>(() => CategoryPage(category: c));

  static void openSearch() => Get.to<void>(
    () => const SearchPage(),
    transition: Transition.fadeIn,
    duration: const Duration(milliseconds: 200),
  );

  static void openHistory() => Get.to<void>(() => const HistoryPage());

  static void openManageSources() =>
      Get.to<void>(() => const ManageSourcesPage());

  static void openNotifications() =>
      Get.to<void>(() => const NotificationsPage());

  static void openContact() => Get.to<void>(() => const ContactPage());
}
