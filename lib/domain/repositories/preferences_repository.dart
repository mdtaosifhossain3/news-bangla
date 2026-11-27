/// Reader preferences. Kept separate from content storage (ISP).
abstract interface class PreferencesRepository {
  Set<String> followedSourceIds();
  Future<void> setFollowedSourceIds(Set<String> ids);

  List<String> recentSearches();
  Future<void> setRecentSearches(List<String> queries);

  /// 'system' | 'light' | 'dark'
  String themeMode();
  Future<void> setThemeMode(String mode);

  /// Reader text scale for article bodies (0.85–1.4).
  double articleTextScale();
  Future<void> setArticleTextScale(double scale);

  bool onboardingDone();
  Future<void> setOnboardingDone();
}
