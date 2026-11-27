import 'package:flutter_test/flutter_test.dart';
import 'package:shortnewsbd/core/services/local_notifier.dart';
import 'package:shortnewsbd/domain/entities/article.dart';
import 'package:shortnewsbd/domain/entities/news_category.dart';
import 'package:shortnewsbd/domain/services/new_story_selector.dart';

Article a(String id, String source, DateTime? at) => Article(
  id: id.padRight(16, '0'),
  title: 'Title $id',
  url: 'https://x.com/$id',
  sourceId: source,
  sourceName: source,
  category: NewsCategory.national,
  publishedAt: at,
);

void main() {
  const s = NewStorySelector();
  final since = DateTime.utc(2026, 11, 26, 6);
  final now = DateTime.utc(2026, 11, 26, 8);

  test('only followed sources, after watermark, newest first', () {
    final out = s.select(
      [
        a('a1', 'pa', since.add(const Duration(minutes: 10))),
        a('a2', 'pa', since.add(const Duration(minutes: 30))),
        a('a3', 'bbc', since.add(const Duration(minutes: 20))), // not followed
        a('a4', 'pa', since.subtract(const Duration(minutes: 1))), // old
        a('a5', 'pa', null), // undated
      ],
      followedSourceIds: {'pa'},
      since: since,
      now: now,
    );
    expect(out.map((e) => e.title), ['Title a2', 'Title a1']);
  });

  test('future-dated items and duplicates are ignored; cap applies', () {
    final items = [
      for (var i = 0; i < 30; i++)
        a('b$i', 'pa', since.add(Duration(minutes: i + 1))),
      a('b0', 'pa', since.add(const Duration(minutes: 1))), // duplicate id
      a('f1', 'pa', now.add(const Duration(hours: 2))), // future
    ];
    final out = s.select(
      items,
      followedSourceIds: {'pa'},
      since: since,
      now: now,
      max: 5,
    );
    expect(out.length, 5);
    expect(out.any((e) => e.title == 'Title f1'), isFalse);
  });

  test('watermark advances to newest story, never backwards', () {
    final stories = [a('c1', 'pa', since.add(const Duration(minutes: 5)))];
    expect(
      s.nextWatermark(stories, since),
      since.add(const Duration(minutes: 5)),
    );
    expect(s.nextWatermark(const [], since), since);
  });

  test('notification payload round-trips an article', () {
    final original = a('d1abcdef', 'pa', since);
    final back = LocalNotifier.decodePayload(
      LocalNotifier.encodePayload(original),
    )!;
    expect(back.id, original.id);
    expect(back.url, original.url);
    expect(back.publishedAt, original.publishedAt);
    expect(LocalNotifier.decodePayload('not json'), isNull);
  });
}
