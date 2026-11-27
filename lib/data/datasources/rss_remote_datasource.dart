import 'dart:isolate';

import 'package:xml/xml.dart';

import '../../core/error/failure.dart';
import '../../core/error/result.dart';
import '../../core/network/app_http_client.dart';
import '../../core/utils/app_logger.dart';
import '../../domain/entities/article.dart';
import '../../domain/entities/news_source.dart';
import 'rss_parser.dart';

/// Downloads a feed and parses it on a background isolate.
class RssRemoteDataSource {
  RssRemoteDataSource(this._http);

  final AppHttpClient _http;

  Future<Result<List<Article>>> fetch(NewsSource source) async {
    final response = await _http.getBytes(Uri.parse(source.feedUrl));
    switch (response) {
      case Err(:final failure):
        AppLogger.info('${source.id}: $failure');
        return Err(failure);
      case Ok(value: final bytes):
        final request = FeedParseRequest(
          bytes: bytes,
          sourceId: source.id,
          sourceName: source.nameBn,
          homepage: source.homepage,
          defaultCategory: source.defaultCategory,
        );
        try {
          // Heavy XML + HTML work off the UI isolate → no frame drops.
          final articles = await Isolate.run(
            () => const RssParser().parse(request),
          );
          return Ok(articles);
        } on FormatException catch (e) {
          AppLogger.error('${source.id}: not a feed', e);
          return const Err(ParseFailure());
        } on XmlException catch (e) {
          AppLogger.error('${source.id}: malformed XML', e);
          return const Err(ParseFailure());
        } catch (e, s) {
          AppLogger.error('${source.id}: parse crashed', e, s);
          return const Err(ParseFailure());
        }
    }
  }
}
