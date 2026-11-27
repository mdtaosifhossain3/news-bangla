import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app/background/news_check_worker.dart';
import '../../core/services/local_notifier.dart';
import '../../core/utils/app_logger.dart';
import '../../domain/entities/article.dart';
import '../../domain/entities/news_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../domain/services/new_story_selector.dart';
import '../navigation/app_nav.dart';
import '../widgets/app_toast.dart';
import 'feed_controller.dart';
import 'preferences_controller.dart';

/// Notification center state, permission flow and scheduling.
class NotificationController extends GetxController
    with WidgetsBindingObserver {
  NotificationController({
    required NotificationRepository inbox,
    required NotificationPreferences settings,
    required FeedController feed,
    required PreferencesController prefs,
  }) : _inbox = inbox,
       _settings = settings,
       _feed = feed,
       _prefs = prefs;

  final NotificationRepository _inbox;
  final NotificationPreferences _settings;
  final FeedController _feed;
  final PreferencesController _prefs;
  final _selector = const NewStorySelector();

  final RxList<NewsNotification> items = <NewsNotification>[].obs;
  final RxInt unread = 0.obs;
  late final RxBool enabled = _settings.notificationsEnabled().obs;
  final RxBool permissionGranted = true.obs;

  /// Notifications only actually arrive when both are true.
  bool get active => enabled.value && permissionGranted.value;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    LocalNotifier.onTap = openFromPayload;
    load();
    _checkPermission();
    // Each finished refresh feeds new followed-source stories into the inbox.
    ever<bool>(_feed.isRefreshing, (refreshing) {
      if (!refreshing) _ingest(_feed.articles);
    });
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The background worker may have added items while we were away.
    if (state == AppLifecycleState.resumed) {
      load();
      _checkPermission();
    }
  }

  Future<void> load() async {
    try {
      final results = await Future.wait([_inbox.inbox(), _inbox.unreadCount()]);
      items.assignAll(results[0] as List<NewsNotification>);
      unread.value = results[1] as int;
    } catch (e, s) {
      AppLogger.error('Inbox load failed', e, s);
    }
  }

  /// Called once the shell is on screen: open a launch notification, and
  /// ask for permission the first time (after onboarding, never mid-flow).
  Future<void> onShellReady() async {
    final payload = await LocalNotifier.launchPayload();
    if (payload != null) openFromPayload(payload);

    if (!_settings.notificationPromptShown()) {
      await _settings.setNotificationPromptShown();
      if (enabled.value) await _requestPermission();
    }
    if (active) await NewsCheckScheduler.enable();
  }

  Future<void> setEnabled(bool value) async {
    if (value) {
      final granted = await _requestPermission();
      if (!granted) return; // dialog/toast already shown
      enabled.value = true;
      await _settings.setNotificationsEnabled(true);
      await NewsCheckScheduler.enable();
      AppToast.show('নোটিফিকেশন চালু হয়েছে');
    } else {
      enabled.value = false;
      await _settings.setNotificationsEnabled(false);
      await NewsCheckScheduler.disable();
      AppToast.show('নোটিফিকেশন বন্ধ করা হয়েছে');
    }
  }

  /// Debug-only: pretend the last check was 3 hours ago and run the worker.
  Future<void> debugTriggerCheck() async {
    assert(kDebugMode);
    await _settings.setLastStorySeenAt(
      DateTime.now().toUtc().subtract(const Duration(hours: 3)),
    );
    await NewsCheckScheduler.runOnceNow();
    AppToast.show('ব্যাকগ্রাউন্ড চেক শুরু হয়েছে');
  }

  Future<void> markAllRead() async {
    if (unread.value == 0) return;
    unread.value = 0;
    items.assignAll(
      items.map(
        (n) => NewsNotification(
          article: n.article,
          receivedAt: n.receivedAt,
          read: true,
        ),
      ),
    );
    try {
      await _inbox.markAllRead();
    } catch (e) {
      AppLogger.error('markAllRead failed', e);
    }
  }

  Future<void> clearAll() async {
    final backup = items.toList();
    items.clear();
    unread.value = 0;
    try {
      await _inbox.clear();
    } catch (e) {
      items.assignAll(backup);
      AppToast.error('মুছে ফেলা যায়নি');
    }
  }

  void open(NewsNotification n) {
    if (!n.read) {
      final i = items.indexWhere((x) => x.id == n.id);
      if (i >= 0) {
        items[i] = NewsNotification(
          article: n.article,
          receivedAt: n.receivedAt,
          read: true,
        );
        unread.value = (unread.value - 1).clamp(0, 1 << 30);
      }
      _inbox.markRead(n.id);
    }
    // Prefer the in-memory copy, which has the full article body.
    AppNav.openArticle(_feed.byId(n.id) ?? n.article);
  }

  void openFromPayload(String? payload) {
    if (payload == LocalNotifier.inboxPayload) {
      AppNav.openNotifications();
      return;
    }
    final a = LocalNotifier.decodePayload(payload);
    if (a == null) return;
    _inbox.markRead(a.id).then((_) => load());
    AppNav.openArticle(_feed.byId(a.id) ?? a);
  }

  // ── Internals ────────────────────────────────────────────────────────────

  Future<void> _ingest(List<Article> articles) async {
    try {
      await _settings.reload(); // the worker may have moved the watermark
      final since = _settings.lastStorySeenAt();
      final now = DateTime.now().toUtc();
      if (since == null) {
        await _settings.setLastStorySeenAt(now);
        return;
      }
      final fresh = _selector.select(
        articles,
        followedSourceIds: _prefs.followed,
        since: since,
      );
      if (fresh.isEmpty) return;
      await _inbox.addAll(fresh);
      await _settings.setLastStorySeenAt(_selector.nextWatermark(fresh, since));
      await load();
    } catch (e, s) {
      AppLogger.error('Inbox ingest failed', e, s);
    }
  }

  Future<void> _checkPermission() async {
    try {
      permissionGranted.value = await Permission.notification.isGranted;
    } catch (_) {
      permissionGranted.value = true; // platforms without runtime permission
    }
  }

  /// Requests POST_NOTIFICATIONS (Android 13+). If permanently denied, offers
  /// to open system settings — the OS won't show the prompt again.
  Future<bool> _requestPermission() async {
    try {
      var status = await Permission.notification.status;
      if (status.isGranted) {
        permissionGranted.value = true;
        return true;
      }
      if (!status.isPermanentlyDenied) {
        status = await Permission.notification.request();
      }
      permissionGranted.value = status.isGranted;
      if (status.isGranted) return true;
      if (status.isPermanentlyDenied) await _offerSettings();
      return false;
    } catch (e) {
      AppLogger.error('Permission request failed', e);
      return false;
    }
  }

  Future<void> _offerSettings() async {
    final go = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('নোটিফিকেশনের অনুমতি প্রয়োজন'),
        content: const Text(
          'নতুন খবরের নোটিফিকেশন পেতে সেটিংস থেকে এই অ্যাপের নোটিফিকেশন চালু করুন।',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('পরে'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('সেটিংস খুলুন'),
          ),
        ],
      ),
    );
    if (go == true) await openAppSettings();
  }
}
