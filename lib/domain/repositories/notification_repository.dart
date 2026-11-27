import '../entities/article.dart';
import '../entities/news_notification.dart';

/// The notification center inbox.
abstract interface class NotificationRepository {
  Future<List<NewsNotification>> inbox({int limit = 150});
  Future<int> unreadCount();

  /// Adds stories not already in the inbox (existing read state is kept).
  Future<void> addAll(List<Article> articles);
  Future<void> markRead(String articleId);
  Future<void> markAllRead();
  Future<void> clear();
}

/// Notification settings, separate from general preferences (ISP) because
/// the background worker needs only these.
abstract interface class NotificationPreferences {
  bool notificationsEnabled();
  Future<void> setNotificationsEnabled(bool enabled);

  /// Watermark: stories published after this are "new".
  DateTime? lastStorySeenAt();
  Future<void> setLastStorySeenAt(DateTime utc);

  /// Whether the one-time permission prompt was already shown.
  bool notificationPromptShown();
  Future<void> setNotificationPromptShown();

  /// Re-reads values written by another isolate (the background worker).
  Future<void> reload();
}
