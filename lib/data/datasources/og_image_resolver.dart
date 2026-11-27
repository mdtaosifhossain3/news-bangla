import 'dart:convert';

import '../../core/concurrency/semaphore.dart';
import '../../core/error/failure.dart';
import '../../core/error/result.dart';
import '../../core/network/app_http_client.dart';
import '../image/image_url_normalizer.dart';

/// Finds `og:image` / `twitter:image` for articles whose feed item had no
/// picture (e.g. Jago News).
///
/// The old code fetched *every* article page up-front, which made refresh
/// take a long time. This resolver is lazy (called only for cards that become
/// visible), downloads at most [_maxBytes] (just the `<head>`), runs at most 3
/// requests at once, and de-duplicates in-flight lookups.
class OgImageResolver {
  OgImageResolver(this._http);

  final AppHttpClient _http;
  final Semaphore _gate = Semaphore(3);
  final Map<String, Future<String?>> _inFlight = {};

  static const int _maxBytes = 96 * 1024;

  static final List<RegExp> _patterns = [
    for (final key in [
      'og:image',
      'og:image:url',
      'twitter:image',
      'twitter:image:src',
    ]) ...[
      RegExp(
        '<meta[^>]+(?:property|name)\\s*=\\s*["\']$key["\'][^>]*content\\s*=\\s*["\']([^"\']+)["\']',
        caseSensitive: false,
      ),
      RegExp(
        '<meta[^>]+content\\s*=\\s*["\']([^"\']+)["\'][^>]*(?:property|name)\\s*=\\s*["\']$key["\']',
        caseSensitive: false,
      ),
    ],
  ];

  Future<String?> resolve(String pageUrl) {
    return _inFlight.putIfAbsent(pageUrl, () async {
      try {
        return await _gate.run(() => _lookup(pageUrl));
      } finally {
        _inFlight.remove(pageUrl);
      }
    });
  }

  Future<String?> _lookup(String pageUrl) async {
    final Uri uri;
    try {
      uri = Uri.parse(pageUrl);
    } catch (_) {
      return null;
    }
    if (_refusingHosts.contains(uri.host)) return null;
    final result = await _http.getBytes(uri, maxBytes: _maxBytes);
    switch (result) {
      case Err(:final failure):
        // The publisher allows its RSS feed but refuses page fetches. Respect
        // that: stop asking this host for the rest of the session instead of
        // sending one refused request per card.
        if (failure is HttpFailure &&
            const {401, 403, 429}.contains(failure.statusCode)) {
          _refusingHosts.add(uri.host);
        }
        return null;
      case Ok(value: final bytes):
        return extract(utf8.decode(bytes, allowMalformed: true), pageUrl);
    }
  }

  /// Hosts that refused page requests this session (circuit breaker).
  final Set<String> _refusingHosts = {};

  /// Visible for testing.
  static String? extract(String html, String pageUrl) {
    for (final p in _patterns) {
      final m = p.firstMatch(html);
      final normalized = ImageUrlNormalizer.normalize(
        m?.group(1),
        baseUrl: pageUrl,
      );
      if (normalized != null) return normalized;
    }
    return null;
  }
}
