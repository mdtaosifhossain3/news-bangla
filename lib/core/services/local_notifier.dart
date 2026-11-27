import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../domain/entities/article.dart';
import '../utils/app_logger.dart';

/// Posts system notifications. Works in the main isolate and in the
/// background worker isolate (call [init] in each).
abstract final class LocalNotifier {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const channelId = 'new_stories';

  /// Payload of the group summary: opens the notification center.
  static const inboxPayload = 'inbox';
  static const _groupKey = 'newsflutt.new_stories';
  static const _summaryId = 0x0FFFFFFF;

  /// Called when the user taps a notification while the app is running.
  static void Function(String? payload)? onTap;

  static Future<void> init() async {
    if (_ready) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_stat_news'),
        ),
        onDidReceiveNotificationResponse: (r) => onTap?.call(r.payload),
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              channelId,
              'নতুন খবর',
              description: 'আপনার ফলো করা সংবাদ মাধ্যমের নতুন খবর',
              importance: Importance.high,
            ),
          );
      _ready = true;
    } catch (e, s) {
      AppLogger.error('Notification init failed', e, s);
    }
  }

  /// Payload of the notification that cold-started the app, if any.
  static Future<String?> launchPayload() async {
    try {
      final d = await _plugin.getNotificationAppLaunchDetails();
      return (d?.didNotificationLaunchApp ?? false)
          ? d!.notificationResponse?.payload
          : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> showStory(Article a) async {
    await init();
    final payload = encodePayload(a);
    try {
      await _plugin.show(
        id: _idFor(a.id),
        title: a.sourceName,
        body: a.title,
        payload: payload,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            'নতুন খবর',
            importance: Importance.high,
            priority: Priority.high,
            groupKey: _groupKey,
            category: AndroidNotificationCategory.recommendation,
            color: const Color(0xFF5DB664),
            // Title = source, text = headline (expandable). No summaryText:
            // Android already shows the title, it would repeat the source.
            styleInformation: BigTextStyleInformation(a.title),
            when: a.publishedAt?.millisecondsSinceEpoch,
            showWhen: a.publishedAt != null,
          ),
        ),
      );
    } catch (e) {
      AppLogger.error('Show notification failed', e);
    }
  }

  /// Group summary so several stories collapse into one stack.
  static Future<void> showSummary(int count) async {
    await init();
    try {
      await _plugin.show(
        id: _summaryId,
        title: 'নতুন খবর',
        body: '$countটি নতুন খবর এসেছে',
        payload: inboxPayload,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            'নতুন খবর',
            groupKey: _groupKey,
            setAsGroupSummary: true,
            color: Color(0xFF5DB664),
          ),
        ),
      );
    } catch (e) {
      AppLogger.error('Show summary failed', e);
    }
  }

  static String encodePayload(Article a) => jsonEncode({
    'id': a.id,
    'title': a.title,
    'url': a.url,
    'sourceId': a.sourceId,
    'sourceName': a.sourceName,
    'category': a.category.name,
    'summary': a.summary,
    'imageUrl': a.imageUrl,
    'publishedAt': a.publishedAt?.toIso8601String(),
  });

  static Article? decodePayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      return Article.tryFromJson(
        (jsonDecode(payload) as Map).cast<String, Object?>(),
      );
    } catch (_) {
      return null;
    }
  }

  /// Stable 31-bit id per article so re-posting replaces instead of duplicating.
  static int _idFor(String articleId) =>
      int.parse(articleId.substring(0, 7), radix: 16);
}
