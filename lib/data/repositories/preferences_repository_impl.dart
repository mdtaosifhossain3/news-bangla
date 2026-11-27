import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/notification_repository.dart';
import '../../domain/repositories/preferences_repository.dart';

class PreferencesRepositoryImpl
    implements PreferencesRepository, NotificationPreferences {
  PreferencesRepositoryImpl(this._prefs);

  final SharedPreferences _prefs;

  static const _kFollowed = 'followed_sources';
  static const _kRecent = 'recent_searches';
  static const _kTheme = 'theme_mode';
  static const _kTextScale = 'article_text_scale';
  static const _kOnboarding = 'onboarding_done';
  static const _kNotifEnabled = 'notifications_enabled';
  static const _kLastSeen = 'last_story_seen_at';
  static const _kNotifPrompt = 'notification_prompt_shown';

  /// Default follows so the Following tab is useful on first launch.
  static const _defaultFollowed = {'prothomalo', 'bbcbangla', 'dhakapost'};

  @override
  Set<String> followedSourceIds() =>
      _prefs.getStringList(_kFollowed)?.toSet() ?? _defaultFollowed;

  @override
  Future<void> setFollowedSourceIds(Set<String> ids) =>
      _prefs.setStringList(_kFollowed, ids.toList());

  @override
  List<String> recentSearches() => _prefs.getStringList(_kRecent) ?? const [];

  @override
  Future<void> setRecentSearches(List<String> queries) =>
      _prefs.setStringList(_kRecent, queries);

  @override
  String themeMode() => _prefs.getString(_kTheme) ?? 'system';

  @override
  Future<void> setThemeMode(String mode) => _prefs.setString(_kTheme, mode);

  @override
  double articleTextScale() =>
      (_prefs.getDouble(_kTextScale) ?? 1.0).clamp(0.85, 1.4);

  @override
  Future<void> setArticleTextScale(double scale) =>
      _prefs.setDouble(_kTextScale, scale.clamp(0.85, 1.4));

  @override
  bool onboardingDone() => _prefs.getBool(_kOnboarding) ?? false;

  @override
  Future<void> setOnboardingDone() => _prefs.setBool(_kOnboarding, true);

  // ── Notifications ───────────────────────────────────────────────────────

  @override
  bool notificationsEnabled() => _prefs.getBool(_kNotifEnabled) ?? true;

  @override
  Future<void> setNotificationsEnabled(bool enabled) =>
      _prefs.setBool(_kNotifEnabled, enabled);

  @override
  DateTime? lastStorySeenAt() {
    final ms = _prefs.getInt(_kLastSeen);
    return ms == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  @override
  Future<void> setLastStorySeenAt(DateTime utc) =>
      _prefs.setInt(_kLastSeen, utc.toUtc().millisecondsSinceEpoch);

  @override
  bool notificationPromptShown() => _prefs.getBool(_kNotifPrompt) ?? false;

  @override
  Future<void> setNotificationPromptShown() =>
      _prefs.setBool(_kNotifPrompt, true);

  @override
  Future<void> reload() => _prefs.reload();
}
