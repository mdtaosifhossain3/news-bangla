/// Turns whatever a feed calls an "image" into a URL Flutter can reliably
/// decode at a sensible resolution — or null if it is not a real photo.
///
/// Fixes seen in the wild:
/// * protocol-relative (`//cdn…`) and relative (`/media/…`) URLs
/// * `http://` (blocked by Android's cleartext policy) → `https://`
/// * HTML-escaped `&amp;` in query strings
/// * tracking pixels, avatars, SVG/GIF icons
/// * Prothom Alo serves AVIF (Flutter can't decode) → force WebP via CDN params
/// * Ittefaq 300×300 square crops → full-aspect 800px
/// * BBC 240px thumbnails → 800px
/// * WordPress `-150x150.jpg` thumbnails → original
///
/// Pure and isolate-safe.
abstract final class ImageUrlNormalizer {
  /// Target decode width; cards never need more than this.
  static const int targetWidth = 800;

  static final _blocked = RegExp(
    r'(pixel|tracking|beacon|feedburner|doubleclick|gravatar|/avatar|/logo|logo\.|favicon|spacer|blank\.(gif|png)|1x1|emoji|/icons?/|share-?button|placeholder)',
    caseSensitive: false,
  );

  static final _wpThumb = RegExp(
    r'-\d{2,4}x\d{2,4}(\.(?:jpe?g|png|webp))$',
    caseSensitive: false,
  );

  static String? normalize(String? raw, {String? baseUrl}) {
    if (raw == null) return null;
    var url = raw.trim().replaceAll('&amp;', '&');
    if (url.isEmpty || url.startsWith('data:')) return null;

    if (url.startsWith('//')) {
      url = 'https:$url';
    } else if (!url.startsWith('http')) {
      if (baseUrl == null) return null;
      try {
        url = Uri.parse(baseUrl).resolve(url).toString();
      } catch (_) {
        return null;
      }
    }
    if (url.startsWith('http://')) url = 'https://${url.substring(7)}';

    final Uri uri;
    try {
      uri = Uri.parse(url);
    } catch (_) {
      return null;
    }
    if (uri.host.isEmpty) return null;

    final path = uri.path.toLowerCase();
    if (path.endsWith('.svg') ||
        path.endsWith('.gif') ||
        path.endsWith('.ico')) {
      return null;
    }
    if (_blocked.hasMatch(url)) return null;

    return _upgrade(uri).toString();
  }

  static Uri _upgrade(Uri uri) {
    final host = uri.host;

    // Prothom Alo (imgix-style CDN): AVIF originals → WebP at target width.
    if (host.endsWith('media.prothomalo.com')) {
      return uri.replace(
        queryParameters: {
          'w': '$targetWidth',
          'auto': 'format,compress',
          'fmt': 'webp',
        },
      );
    }

    // Ittefaq: /contents/cache/images/300x300x1/… → 800x0x1 (keep aspect).
    if (host.contains('ittefaqbd.com')) {
      final p = uri.path.replaceFirst(
        RegExp(r'/images/\d+x\d+x\d+/'),
        '/images/${targetWidth}x0x1/',
      );
      return uri.replace(path: p);
    }

    // BBC iChef: /ace/ws/240/… → /ace/ws/800/…
    if (host.contains('ichef.bbci.co.uk')) {
      final p = uri.path.replaceFirst(
        RegExp(r'/(ws|standard)/\d+/'),
        '/ws/$targetWidth/',
      );
      return uri.replace(path: p);
    }

    // WordPress thumbnails: image-150x150.jpg → image.jpg
    if (uri.path.contains('/wp-content/uploads/')) {
      final p = uri.path.replaceFirstMapped(_wpThumb, (m) => m.group(1)!);
      if (p != uri.path) return uri.replace(path: p);
    }
    return uri;
  }
}
