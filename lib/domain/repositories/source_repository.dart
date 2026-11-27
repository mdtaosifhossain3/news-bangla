import '../entities/news_source.dart';

abstract interface class SourceRepository {
  List<NewsSource> all();
  NewsSource? byId(String id);
}
