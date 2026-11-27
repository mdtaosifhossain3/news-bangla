import '../entities/article.dart';

/// The reader's personal library: saved articles and reading history.
abstract interface class LibraryRepository {
  Future<List<Article>> bookmarks();
  Future<Set<String>> bookmarkIds();
  Future<void> addBookmark(Article article);
  Future<void> removeBookmark(String articleId);

  Future<List<Article>> history({int limit = 200});
  Future<void> recordRead(Article article);
  Future<void> clearHistory();
}
