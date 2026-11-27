import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shortnewsbd/data/datasources/rss_parser.dart';
import 'package:shortnewsbd/domain/entities/article.dart';
import 'package:shortnewsbd/domain/entities/news_category.dart';
import 'package:shortnewsbd/domain/services/category_classifier.dart';

List<Article> parseFixture(String name, {NewsCategory? defaultCategory}) {
  final bytes = File('test/fixtures/$name.xml').readAsBytesSync();
  return const RssParser().parse(
    FeedParseRequest(
      bytes: Uint8List.fromList(bytes),
      sourceId: name,
      sourceName: name,
      homepage: 'https://example.com',
      defaultCategory: defaultCategory,
    ),
  );
}

void main() {
  const fixtures = [
    'prothomalo', 'ittefaq', 'jagonews', 'bbc', 'channel24', //
    'dhakapost', 'banglanews24', 'risingbd', 'banglatribune',
  ];

  for (final name in fixtures) {
    test('$name: parses items with title, url, date', () {
      final items = parseFixture(name);
      expect(items, isNotEmpty);
      for (final a in items) {
        expect(a.title.trim(), isNotEmpty);
        expect(a.url, startsWith('https://'));
        // BBC "live" pages legitimately omit <pubDate>.
        if (!a.url.contains('/live/')) {
          expect(a.publishedAt, isNotNull, reason: 'date for ${a.url}');
          expect(a.publishedAt!.year, 2026);
        }
        if (a.imageUrl != null) {
          expect(a.imageUrl, startsWith('https://'));
        }
      }
    });
  }

  test('feeds that ship images yield images for every item', () {
    for (final name in [
      'prothomalo',
      'bbc',
      'channel24',
      'dhakapost',
      'banglanews24',
      'risingbd',
      'ittefaq',
    ]) {
      final items = parseFixture(name);
      expect(items.where((a) => !a.hasImage), isEmpty, reason: name);
    }
  });

  test('Prothom Alo AVIF images are rewritten to WebP at 800px', () {
    final img = parseFixture('prothomalo').first.imageUrl!;
    expect(img, contains('media.prothomalo.com'));
    expect(img, contains('fmt=webp'));
    expect(img, contains('w=800'));
  });

  test('Ittefaq square crops are upgraded to full-aspect 800px', () {
    final img = parseFixture('ittefaq').first.imageUrl!;
    expect(img, contains('/images/800x0x1/'));
  });

  test('BBC 240px thumbnails are upgraded to 800px', () {
    final items = parseFixture('bbc');
    expect(items.first.imageUrl, contains('/ws/800/'));
    // Tracking params stripped from the link.
    expect(items.first.url, isNot(contains('at_medium')));
  });

  test('categories come from Bangla labels and URL slugs', () {
    final jago = parseFixture('jagonews');
    expect(jago.first.category, NewsCategory.economy); // <category>economy
    final ittefaq = parseFixture('ittefaq');
    expect(ittefaq.first.category, NewsCategory.national); // জাতীয়
    final dhakapost = parseFixture('dhakapost');
    expect(dhakapost.first.category, NewsCategory.national); // /national/
  });

  test('ids are stable and unique', () {
    final a = parseFixture('banglatribune');
    final b = parseFixture('banglatribune');
    expect(a.map((e) => e.id), b.map((e) => e.id));
    expect(a.map((e) => e.id).toSet().length, a.length);
  });

  test('summaries are plain text', () {
    for (final name in fixtures) {
      for (final a in parseFixture(name)) {
        expect(a.summary, isNot(contains('<')), reason: name);
      }
    }
  });

  test('atom:author yields only the name, not the uri', () {
    for (final a in parseFixture('prothomalo')) {
      if (a.author != null) {
        expect(a.author, isNot(contains('/api/')));
        expect(a.author, isNot(contains('/')));
      }
    }
  });

  test('bare author labels like "লেখা:" are dropped', () {
    const xml =
        '<rss xmlns:dc="http://purl.org/dc/elements/1.1/"><channel>'
        '<item><title>T</title><link>https://x.com/a</link><dc:creator>লেখা:</dc:creator></item>'
        '<item><title>U</title><link>https://x.com/b</link><dc:creator>রহিম উদ্দিন</dc:creator></item>'
        '</channel></rss>';
    final items = const RssParser().parse(
      FeedParseRequest(
        bytes: Uint8List.fromList(utf8.encode(xml)),
        sourceId: 'a',
        sourceName: 'a',
        homepage: 'https://x.com',
      ),
    );
    expect(items[0].author, isNull);
    expect(items[1].author, 'রহিম উদ্দিন');
  });

  test('short keywords only match whole words in feed labels', () {
    const c = CategoryClassifier();
    // "ai" inside Taiwan, "ict" inside conflict, "bank" inside West Bank.
    expect(c.classify(feedCategories: ['Taiwan']), NewsCategory.others);
    expect(
      c.classify(feedCategories: ['Israel-Gaza conflict']),
      NewsCategory.others,
    );
    expect(c.classify(feedCategories: ['West Bank']), NewsCategory.others);
    // বিদেশ (foreign) must not match দেশ (country).
    expect(c.classify(feedCategories: ['বিদেশ']), isNot(NewsCategory.national));
    // Real matches still work.
    expect(c.classify(feedCategories: ['AI']), NewsCategory.technology);
    expect(c.classify(feedCategories: ['Technology']), NewsCategory.technology);
    expect(c.classify(feedCategories: ['দেশ']), NewsCategory.national);
    expect(c.classify(feedCategories: ['খেলাধুলা']), NewsCategory.sports);
  });

  test('junk after the closing </rss> (Cloudflare script) is ignored', () {
    const xml =
        '<?xml version="1.0"?><rss version="2.0"><channel>'
        '<item><title>T</title><link>https://x.com/a</link></item>'
        '</channel></rss><script>(function(){var a=1;})();</script>';
    final items = const RssParser().parse(
      FeedParseRequest(
        bytes: Uint8List.fromList(utf8.encode(xml)),
        sourceId: 'a',
        sourceName: 'a',
        homepage: 'https://x.com',
      ),
    );
    expect(items.single.title, 'T');
  });

  test('Atom feeds parse', () {
    const atom = '''<?xml version="1.0"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <entry>
    <title>Hello</title>
    <link rel="alternate" href="https://x.com/sports/1"/>
    <updated>2026-11-26T10:00:00Z</updated>
    <summary>World</summary>
  </entry>
</feed>''';
    final items = const RssParser().parse(
      FeedParseRequest(
        bytes: Uint8List.fromList(atom.codeUnits),
        sourceId: 'a',
        sourceName: 'a',
        homepage: 'https://x.com',
      ),
    );
    expect(items.single.title, 'Hello');
    expect(items.single.category, NewsCategory.sports);
  });

  test('malformed XML with bare ampersands is repaired', () {
    const bad =
        '<rss><channel><item><title>A & B</title>'
        '<link>https://x.com/a</link></item></channel></rss>';
    final items = const RssParser().parse(
      FeedParseRequest(
        bytes: Uint8List.fromList(bad.codeUnits),
        sourceId: 'a',
        sourceName: 'a',
        homepage: 'https://x.com',
      ),
    );
    expect(items.single.title, 'A & B');
  });

  test('HTML pages are rejected as non-feeds', () {
    const html = '<html><body>Not found</body></html>';
    expect(
      () => const RssParser().parse(
        FeedParseRequest(
          bytes: Uint8List.fromList(html.codeUnits),
          sourceId: 'a',
          sourceName: 'a',
          homepage: 'https://x.com',
        ),
      ),
      throwsFormatException,
    );
  });
}
