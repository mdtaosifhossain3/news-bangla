import 'package:flutter_test/flutter_test.dart';
import 'package:shortnewsbd/core/concurrency/semaphore.dart';
import 'package:shortnewsbd/core/utils/date_parser.dart';
import 'package:shortnewsbd/data/datasources/og_image_resolver.dart';
import 'package:shortnewsbd/data/image/image_url_normalizer.dart';

void main() {
  group('FeedDateParser', () {
    final now = DateTime.utc(2026, 11, 26, 12);
    DateTime? p(String s) => FeedDateParser.parse(s, now: now);

    test('RFC 822 with GMT', () {
      expect(
        p('Thu, 26 Nov 2026 06:01:26 GMT'),
        DateTime.utc(2026, 11, 26, 6, 1, 26),
      );
    });
    test('RFC 822 with +0600 and +06:00', () {
      expect(
        p('Thu, 26 Nov 2026 11:44:41 +0600'),
        DateTime.utc(2026, 11, 26, 5, 44, 41),
      );
      expect(
        p('Thu, 26 Nov 2026 11:44:41 +06:00'),
        DateTime.utc(2026, 11, 26, 5, 44, 41),
      );
    });
    test('no zone → Dhaka time', () {
      expect(
        p('Thu, 26 Nov 2026 11:41:19'),
        DateTime.utc(2026, 11, 26, 5, 41, 19),
      );
    });
    test('long weekday/month with commas', () {
      expect(
        p('Thursday, 26 November 2026, 12:02:00 +0600'),
        DateTime.utc(2026, 11, 26, 6, 2),
      );
    });
    test('two-digit year', () {
      expect(p('Fri, 22 Jul 22 18:00:00 +0600'), DateTime.utc(2022, 7, 22, 12));
    });
    test('ISO 8601', () {
      expect(
        p('2026-11-26T12:02:43+06:00'),
        DateTime.utc(2026, 11, 26, 6, 2, 43),
      );
    });
    test('future dates clamp to now; garbage → null', () {
      expect(p('Thu, 26 Nov 2026 23:00:00 GMT'), now);
      expect(p('yesterday'), isNull);
      expect(p(''), isNull);
    });
  });

  group('ImageUrlNormalizer', () {
    String? n(String s, [String? base]) =>
        ImageUrlNormalizer.normalize(s, baseUrl: base);

    test('protocol-relative, relative and http are fixed', () {
      expect(n('//cdn.x.com/a.jpg'), 'https://cdn.x.com/a.jpg');
      expect(
        n('/media/a.jpg', 'https://x.com/news/1'),
        'https://x.com/media/a.jpg',
      );
      expect(n('http://x.com/a.jpg'), 'https://x.com/a.jpg');
      expect(
        n('https://x.com/a.jpg?a=1&amp;b=2'),
        'https://x.com/a.jpg?a=1&b=2',
      );
    });
    test('junk is rejected', () {
      expect(n(''), isNull);
      expect(n('data:image/png;base64,AAA'), isNull);
      expect(n('https://x.com/pixel.gif'), isNull);
      expect(n('https://x.com/logo.svg'), isNull);
      expect(n('https://secure.gravatar.com/avatar/abc'), isNull);
    });
    test('WordPress thumbnail suffix removed', () {
      expect(
        n('https://x.com/wp-content/uploads/2026/11/pic-150x150.jpg'),
        'https://x.com/wp-content/uploads/2026/11/pic.jpg',
      );
    });
  });

  test('OG image extraction handles either attribute order', () {
    const a = '<meta property="og:image" content="https://x.com/a.jpg">';
    const b = '<meta content="//x.com/b.jpg" name="twitter:image">';
    expect(
      OgImageResolver.extract(a, 'https://x.com/1'),
      'https://x.com/a.jpg',
    );
    expect(
      OgImageResolver.extract(b, 'https://x.com/1'),
      'https://x.com/b.jpg',
    );
    expect(OgImageResolver.extract('<html></html>', 'https://x.com/1'), isNull);
  });

  test('Semaphore never exceeds its limit', () async {
    final gate = Semaphore(3);
    var running = 0, peak = 0;
    await Future.wait(
      List.generate(
        12,
        (_) => gate.run(() async {
          running++;
          if (running > peak) peak = running;
          await Future<void>.delayed(const Duration(milliseconds: 5));
          running--;
        }),
      ),
    );
    expect(peak, 3);
  });
}
