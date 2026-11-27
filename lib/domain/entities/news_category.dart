/// Editorial sections used across all sources. Each portal tags stories
/// differently (Bangla labels, English slugs, URL paths); the
/// [CategoryClassifier] maps them onto this shared vocabulary.
enum NewsCategory {
  national('জাতীয়', 'National'),
  politics('রাজনীতি', 'Politics'),
  international('আন্তর্জাতিক', 'International'),
  economy('অর্থনীতি', 'Economy'),
  sports('খেলা', 'Sports'),
  entertainment('বিনোদন', 'Entertainment'),
  technology('প্রযুক্তি', 'Technology'),
  lifestyle('জীবনযাপন', 'Lifestyle'),
  health('স্বাস্থ্য', 'Health'),
  education('শিক্ষা', 'Education'),
  opinion('মতামত', 'Opinion'),
  others('অন্যান্য', 'Others');

  const NewsCategory(this.labelBn, this.labelEn);

  final String labelBn;
  final String labelEn;

  static NewsCategory fromName(String? name) => NewsCategory.values.firstWhere(
    (c) => c.name == name,
    orElse: () => NewsCategory.others,
  );
}
