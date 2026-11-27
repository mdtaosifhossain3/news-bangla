import 'package:get/get.dart';

import '../../core/utils/app_logger.dart';
import '../../domain/entities/article.dart';
import '../../domain/repositories/library_repository.dart';
import '../widgets/app_toast.dart';

/// Saved articles and reading history.
class LibraryController extends GetxController {
  LibraryController(this._repo);

  final LibraryRepository _repo;

  final RxSet<String> bookmarkIds = <String>{}.obs;
  final RxList<Article> bookmarks = <Article>[].obs;
  final RxList<Article> history = <Article>[].obs;
  final RxBool loading = true.obs;

  @override
  void onInit() {
    super.onInit();
    reload();
  }

  Future<void> reload() async {
    try {
      final results = await Future.wait([_repo.bookmarks(), _repo.history()]);
      bookmarks.assignAll(results[0]);
      history.assignAll(results[1]);
      bookmarkIds
        ..clear()
        ..addAll(bookmarks.map((a) => a.id));
    } catch (e, s) {
      AppLogger.error('Library load failed', e, s);
    } finally {
      loading.value = false;
    }
  }

  bool isBookmarked(String id) => bookmarkIds.contains(id);

  /// Optimistic toggle: UI flips instantly, rolls back if storage fails.
  Future<void> toggleBookmark(Article article) async {
    final wasSaved = bookmarkIds.contains(article.id);
    if (wasSaved) {
      bookmarkIds.remove(article.id);
      bookmarks.removeWhere((a) => a.id == article.id);
    } else {
      bookmarkIds.add(article.id);
      bookmarks.insert(0, article);
    }
    try {
      wasSaved
          ? await _repo.removeBookmark(article.id)
          : await _repo.addBookmark(article);
      AppToast.show(
        wasSaved ? 'সংরক্ষিত তালিকা থেকে সরানো হয়েছে' : 'সংরক্ষণ করা হয়েছে',
      );
    } catch (e, s) {
      AppLogger.error('Bookmark toggle failed', e, s);
      if (wasSaved) {
        bookmarkIds.add(article.id);
        bookmarks.insert(0, article);
      } else {
        bookmarkIds.remove(article.id);
        bookmarks.removeWhere((a) => a.id == article.id);
      }
      AppToast.error('সংরক্ষণ করা যায়নি, আবার চেষ্টা করুন');
    }
  }

  Future<void> recordRead(Article article) async {
    history
      ..removeWhere((a) => a.id == article.id)
      ..insert(0, article);
    try {
      await _repo.recordRead(article);
    } catch (e) {
      AppLogger.error('History write failed', e);
    }
  }

  Future<void> clearHistory() async {
    final backup = history.toList();
    history.clear();
    try {
      await _repo.clearHistory();
    } catch (e) {
      history.assignAll(backup);
      AppToast.error('ইতিহাস মোছা যায়নি');
    }
  }
}
