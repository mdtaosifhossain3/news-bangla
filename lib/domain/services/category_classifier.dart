import '../entities/news_category.dart';

/// Domain service: decides an article's [NewsCategory] from the evidence a feed
/// provides — explicit `<category>` labels first (most reliable), then the URL
/// path, then the source's default. Pure and isolate-safe.
class CategoryClassifier {
  const CategoryClassifier();

  // Order matters: more specific sections are checked before broad ones
  // (e.g. "politics" before "national", "sports" before "international").
  static const List<(NewsCategory, List<String>)> _rules = [
    (
      NewsCategory.politics,
      ['politics', 'rajniti', 'রাজনীতি', 'নির্বাচন', 'election'],
    ),
    (
      NewsCategory.sports,
      [
        'sport',
        'khela',
        'খেলা',
        'খেলাধুলা',
        'cricket',
        'ক্রিকেট',
        'football',
        'ফুটবল',
      ],
    ),
    (
      NewsCategory.entertainment,
      [
        'entertainment',
        'binodon',
        'বিনোদন',
        'cinema',
        'সিনেমা',
        'drama',
        'নাটক',
        'showbiz',
        'music',
        'গান',
        'dhallywood',
        'bollywood',
        'hollywood',
      ],
    ),
    (
      NewsCategory.technology,
      [
        'tech',
        'technology',
        'techno',
        'প্রযুক্তি',
        'science',
        'বিজ্ঞান',
        'biggan',
        'ict',
        'gadget',
        'mobile',
        'মোবাইল',
        'internet',
        'ইন্টারনেট',
        'ai',
      ],
    ),
    (
      NewsCategory.economy,
      [
        'economy',
        'economics',
        'business',
        'অর্থনীতি',
        'বাণিজ্য',
        'banijjo',
        'arthoniti',
        'trade',
        'market',
        'বাজার',
        'stock',
        'শেয়ার',
        'banking',
        'ব্যাংক',
        'corporate',
        'বিজনেস',
      ],
    ),
    (
      NewsCategory.international,
      [
        'international',
        'world',
        'বিশ্ব',
        'আন্তর্জাতিক',
        'foreign',
        'bishwa',
        'asia',
        'europe',
        'america',
        'middle-east',
        'india',
        'ভারত',
        'pakistan',
        'পাকিস্তান',
        'probash',
        'প্রবাস',
      ],
    ),
    (
      NewsCategory.health,
      [
        'health',
        'স্বাস্থ্য',
        'shastho',
        'medical',
        'চিকিৎসা',
        'corona',
        'dengue',
        'ডেঙ্গু',
      ],
    ),
    (
      NewsCategory.education,
      [
        'education',
        'শিক্ষা',
        'campus',
        'ক্যাম্পাস',
        'shikkha',
        'admission',
        'ভর্তি',
        'exam',
        'পরীক্ষা',
      ],
    ),
    (
      NewsCategory.lifestyle,
      [
        'lifestyle',
        'life-style',
        'জীবনযাপন',
        'লাইফস্টাইল',
        'fashion',
        'food',
        'রান্না',
        'travel',
        'ভ্রমণ',
        'religion',
        'ধর্ম',
        'islam',
      ],
    ),
    (
      NewsCategory.opinion,
      [
        'opinion',
        'মতামত',
        'editorial',
        'সম্পাদকীয়',
        'column',
        'কলাম',
        'উপসম্পাদকীয়',
      ],
    ),
    (
      NewsCategory.national,
      [
        'national',
        'জাতীয়',
        'bangladesh',
        'বাংলাদেশ',
        'country',
        'দেশ',
        'saradesh',
        'সারাদেশ',
        'capital',
        'রাজধানী',
        'dhaka',
        'ঢাকা',
        'crime',
        'অপরাধ',
        'court',
        'আদালত',
        'whole-country',
        'samagra',
      ],
    ),
  ];

  NewsCategory classify({
    List<String> feedCategories = const [],
    String url = '',
    NewsCategory? sourceDefault,
  }) {
    // 1. Explicit feed labels — first label is usually the primary section.
    for (final label in feedCategories) {
      final hit = _match(normalizeBangla(label.toLowerCase()));
      if (hit != null) return hit;
    }
    // 2. URL path segments (host excluded so "bangladesh" in domains is ignored).
    final path = _path(url);
    if (path.isNotEmpty) {
      final segments = path.split('/').where((s) => s.isNotEmpty).take(3);
      for (final seg in segments) {
        final hit = _match(seg, wholeToken: true);
        if (hit != null) return hit;
      }
    }
    return sourceDefault ?? NewsCategory.others;
  }

  /// Bangla has two encodings for য় ড় ঢ়: a precomposed code point
  /// (U+09DF/U+09DC/U+09DD) or base letter + nukta (U+09BC). Publishers mix
  /// them, so both keywords and input are folded to the decomposed form.
  static String normalizeBangla(String s) =>
      s.replaceAll('য়', 'য়').replaceAll('ড়', 'ড়').replaceAll('ঢ়', 'ঢ়');

  static final List<(NewsCategory, List<String>)> _normalizedRules = [
    for (final (c, ks) in _rules) (c, ks.map(normalizeBangla).toList()),
  ];

  NewsCategory? _match(String text, {bool wholeToken = false}) {
    if (text.isEmpty) return null;
    final tokens = wholeToken ? text.split(RegExp(r'[-_.]')) : const <String>[];
    final labelWords = wholeToken
        ? const <String>{}
        : text.split(RegExp(r'[\s,;:/|&()\-–—_.।]+')).toSet();
    for (final (category, keywords) in _normalizedRules) {
      for (final k in keywords) {
        if (wholeToken) {
          // URL slugs: compare tokens so "ai" doesn't match "dhaka-airport".
          if (text == k || tokens.contains(k)) return category;
          if (k.length >= 5 && text.contains(k)) return category;
        } else if (k.length <= 4 ? labelWords.contains(k) : text.contains(k)) {
          // Feed labels: short keywords must be whole words, otherwise
          // "ai" matches "Taiwan", "ict" matches "conflict" and দেশ matches
          // বিদেশ ("foreign").
          return category;
        }
      }
    }
    return null;
  }

  String _path(String url) {
    try {
      return normalizeBangla(Uri.decodeFull(Uri.parse(url).path).toLowerCase());
    } catch (_) {
      return '';
    }
  }
}
