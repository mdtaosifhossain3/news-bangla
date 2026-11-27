import 'news_category.dart';

/// A news portal (aggregate root of the catalog bounded context).
class NewsSource {
  const NewsSource({
    required this.id,
    required this.name,
    required this.nameBn,
    required this.feedUrl,
    required this.homepage,
    required this.brandColor,
    required this.initials,
    this.language = 'bn',
    this.defaultCategory,
    this.tier = 1,
    this.description = '',
  });

  final String id;
  final String name;
  final String nameBn;
  final String feedUrl;
  final String homepage;

  /// ARGB brand color for the logo avatar (keeps domain free of Flutter types).
  final int brandColor;
  final String initials;
  final String language;

  /// Used for single-topic portals (e.g. a tech site) when nothing else matches.
  final NewsCategory? defaultCategory;

  /// Load priority: tier 1 loads first, higher tiers load afterwards.
  final int tier;
  final String description;

  @override
  bool operator ==(Object other) => other is NewsSource && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
