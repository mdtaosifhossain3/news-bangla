import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../error/failure.dart';
import '../error/result.dart';
import '../utils/app_logger.dart';

/// Thin HTTP wrapper with timeouts, bounded retries, a body-size cap and
/// exception → [Failure] mapping. Single responsibility: transport only.
class AppHttpClient {
  AppHttpClient({
    http.Client? inner,
    this.timeout = const Duration(seconds: 12),
    this.maxRetries = 2,
  }) : _inner = inner ?? http.Client();

  final http.Client _inner;
  final Duration timeout;
  final int maxRetries;

  static const _headers = {
    // Some news CDNs return 403 to unknown agents; a mobile browser UA is accepted.
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 15) AppleWebKit/537.36 (KHTML, like Gecko) '
        'Chrome/130.0 Mobile Safari/537.36 Khobor24/2.0',
    'Accept':
        'application/rss+xml, application/atom+xml, application/xml, text/xml, text/html;q=0.9, */*;q=0.8',
  };

  /// GETs [uri] and returns the raw body bytes.
  ///
  /// [maxBytes] stops reading once that many bytes arrived (used for OG-image
  /// scraping where only `<head>` matters), saving bandwidth and memory.
  Future<Result<Uint8List>> getBytes(Uri uri, {int? maxBytes}) async {
    Failure? last;
    for (var attempt = 0; attempt <= maxRetries; attempt++) {
      if (attempt > 0) {
        await Future<void>.delayed(
          Duration(milliseconds: 400 * (1 << attempt)),
        );
      }
      final result = await _once(uri, maxBytes);
      switch (result) {
        case Ok():
          return result;
        case Err(:final failure):
          last = failure;
          final retryable =
              failure is NetworkFailure ||
              failure is TimeoutFailure ||
              (failure is HttpFailure && failure.isTransient);
          if (!retryable) return result;
      }
    }
    return Err(last ?? const UnknownFailure());
  }

  Future<Result<Uint8List>> _once(Uri uri, int? maxBytes) async {
    try {
      final request = http.Request('GET', uri)..headers.addAll(_headers);
      final response = await _inner.send(request).timeout(timeout);
      if (response.statusCode != 200) {
        // Drain so the connection can be reused.
        unawaited(response.stream.drain<void>().catchError((_) {}));
        return Err(HttpFailure(response.statusCode));
      }
      final builder = BytesBuilder(copy: false);
      final completer = Completer<Uint8List>();
      late final StreamSubscription<List<int>> sub;
      sub = response.stream.listen(
        (chunk) {
          builder.add(chunk);
          if (maxBytes != null && builder.length >= maxBytes) {
            sub.cancel();
            if (!completer.isCompleted) completer.complete(builder.takeBytes());
          }
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete(builder.takeBytes());
        },
        onError: (Object e, StackTrace s) {
          if (!completer.isCompleted) completer.completeError(e, s);
        },
        cancelOnError: true,
      );
      final bytes = await completer.future.timeout(timeout * 2);
      return Ok(bytes);
    } on TimeoutException {
      return const Err(TimeoutFailure());
    } on SocketException {
      return const Err(NetworkFailure());
    } on HandshakeException {
      return const Err(NetworkFailure('নিরাপদ সংযোগ স্থাপন করা যায়নি'));
    } on http.ClientException catch (e) {
      return Err(NetworkFailure(e.message));
    } catch (e, s) {
      AppLogger.error('HTTP GET $uri failed', e, s);
      return const Err(UnknownFailure());
    }
  }

  void close() => _inner.close();
}
