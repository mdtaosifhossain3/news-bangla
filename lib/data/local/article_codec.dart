import 'dart:convert';
import 'dart:isolate';

import '../../domain/entities/article.dart';

/// JSON (de)serialization of article batches on a background isolate —
/// a full cache can be several MB of HTML, too much for the UI thread.
abstract final class ArticleCodec {
  static Future<List<String>> encodeAll(List<Article> articles) {
    if (articles.length < 20) {
      return Future.value(articles.map((a) => jsonEncode(a.toJson())).toList());
    }
    return Isolate.run(
      () => articles.map((a) => jsonEncode(a.toJson())).toList(),
    );
  }

  static Future<List<Article>> decodeAll(List<String> rows) {
    List<Article> decode() => rows
        .map((r) {
          try {
            return Article.tryFromJson(
              (jsonDecode(r) as Map).cast<String, Object?>(),
            );
          } catch (_) {
            return null; // skip a corrupt row instead of failing the whole load
          }
        })
        .whereType<Article>()
        .toList();
    return rows.length < 20 ? Future.value(decode()) : Isolate.run(decode);
  }
}
