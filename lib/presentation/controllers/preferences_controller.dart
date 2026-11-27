import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../domain/repositories/preferences_repository.dart';

class PreferencesController extends GetxController {
  PreferencesController(this._repo);

  final PreferencesRepository _repo;

  late final RxSet<String> followedIds = _repo.followedSourceIds().obs;
  late final RxList<String> recentSearches = _repo.recentSearches().obs;
  late final Rx<ThemeMode> themeMode = _parseTheme(_repo.themeMode()).obs;
  late final RxDouble textScale = _repo.articleTextScale().obs;

  Set<String> get followed => followedIds.toSet();
  bool isFollowing(String sourceId) => followedIds.contains(sourceId);
  bool get onboardingDone => _repo.onboardingDone();

  void toggleFollow(String sourceId) {
    if (!followedIds.remove(sourceId)) followedIds.add(sourceId);
    _repo.setFollowedSourceIds(followedIds.toSet());
  }

  void addRecentSearch(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    recentSearches
      ..remove(q)
      ..insert(0, q);
    if (recentSearches.length > 10) {
      recentSearches.removeRange(10, recentSearches.length);
    }
    _repo.setRecentSearches(recentSearches.toList());
  }

  void removeRecentSearch(String query) {
    recentSearches.remove(query);
    _repo.setRecentSearches(recentSearches.toList());
  }

  void clearRecentSearches() {
    recentSearches.clear();
    _repo.setRecentSearches(const []);
  }

  void setThemeMode(ThemeMode mode) {
    themeMode.value = mode;
    Get.changeThemeMode(mode);
    _repo.setThemeMode(mode.name);
  }

  void setTextScale(double scale) {
    textScale.value = scale.clamp(0.85, 1.4);
    _repo.setArticleTextScale(textScale.value);
  }

  Future<void> completeOnboarding() => _repo.setOnboardingDone();

  static ThemeMode _parseTheme(String s) => ThemeMode.values.firstWhere(
    (m) => m.name == s,
    orElse: () => ThemeMode.system,
  );
}
