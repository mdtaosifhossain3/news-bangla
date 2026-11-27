import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/bangla_format.dart';
import '../../../domain/entities/news_notification.dart';
import '../../controllers/notification_controller.dart';
import '../../navigation/app_nav.dart';
import '../../theme/app_palette.dart';
import '../../widgets/article_cards.dart';
import '../../widgets/common.dart';

/// Notification center: new stories from followed sources, grouped by day.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _ctrl = Get.find<NotificationController>();

  @override
  void initState() {
    super.initState();
    _ctrl.load();
  }

  @override
  void dispose() {
    // Leaving the page clears the badge; unread styling stays visible while here.
    _ctrl.markAllRead();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(
        title: const Text('নোটিফিকেশন'),
        actions: [
          Obx(
            () => _ctrl.items.isEmpty
                ? const SizedBox.shrink()
                : PopupMenuButton<String>(
                    tooltip: 'আরও',
                    onSelected: (v) {
                      if (v == 'read') _ctrl.markAllRead();
                      if (v == 'clear') _confirmClear(context);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'read',
                        child: Text('সব পড়া হয়েছে'),
                      ),
                      PopupMenuItem(value: 'clear', child: Text('সব মুছুন')),
                    ],
                  ),
          ),
        ],
      ),
      body: Obx(() {
        final items = _ctrl.items.toList();
        return CustomScrollView(
          slivers: [
            if (!_ctrl.active)
              SliverToBoxAdapter(child: _DisabledBanner(ctrl: _ctrl)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Gap.page,
                  Gap.sm,
                  Gap.page - 8,
                  Gap.xs,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'ফলো করা মাধ্যমের নতুন খবর এখানে আসবে',
                        style: context.text.bodySmall,
                      ),
                    ),
                    const TextButton(
                      onPressed: AppNav.openManageSources,
                      child: Text('মাধ্যম বাছাই'),
                    ),
                  ],
                ),
              ),
            ),
            if (items.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: StateMessage(
                  icon: Icons.notifications_none_rounded,
                  title: 'এখনো কোনো নোটিফিকেশন নেই',
                  message: 'ফলো করা মাধ্যমে নতুন খবর এলেই জানিয়ে দেব',
                ),
              )
            else
              SliverList.builder(
                itemCount: items.length,
                itemBuilder: (_, i) {
                  final n = items[i];
                  final header = i == 0 || _dayKey(items[i - 1]) != _dayKey(n)
                      ? _dayLabel(n.receivedAt)
                      : null;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (header != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            Gap.page,
                            Gap.lg,
                            Gap.page,
                            Gap.xs,
                          ),
                          child: Text(
                            header,
                            style: context.text.labelLarge?.copyWith(
                              color: p.inkSoft,
                            ),
                          ),
                        ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        color: n.read
                            ? Colors.transparent
                            : p.accent.withValues(alpha: 0.08),
                        child: CompactArticleTile(
                          key: ValueKey('n-${n.id}'),
                          article: n.article,
                          onTap: () => _ctrl.open(n),
                          trailing: n.read
                              ? null
                              : Padding(
                                  padding: const EdgeInsets.only(
                                    left: 8,
                                    top: 6,
                                  ),
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: p.accent,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: MediaQuery.paddingOf(context).bottom + Gap.xl,
              ),
            ),
          ],
        );
      }),
    );
  }

  static String _dayKey(NewsNotification n) {
    final d = n.receivedAt.toLocal();
    return '${d.year}-${d.month}-${d.day}';
  }

  static String _dayLabel(DateTime utc) {
    final d = utc.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'আজ';
    if (diff == 1) return 'গতকাল';
    return BanglaFormat.fullDate(utc);
  }

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('সব নোটিফিকেশন মুছবেন?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('না'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('মুছুন'),
          ),
        ],
      ),
    );
    if (ok == true) _ctrl.clearAll();
  }
}

class _DisabledBanner extends StatelessWidget {
  const _DisabledBanner({required this.ctrl});
  final NotificationController ctrl;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final blockedBySystem = ctrl.enabled.value && !ctrl.permissionGranted.value;
    return Container(
      margin: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.sm),
      padding: const EdgeInsets.all(Gap.lg),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(Radii.lg),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: p.muted, shape: BoxShape.circle),
            child: Icon(Icons.notifications_off_outlined, color: p.inkSoft),
          ),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('নোটিফিকেশন বন্ধ আছে', style: context.text.titleSmall),
                Text(
                  blockedBySystem
                      ? 'ফোনের সেটিংসে অনুমতি দেওয়া নেই'
                      : 'নতুন খবরের খবর পাবেন না',
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => ctrl.setEnabled(true),
            child: const Text('চালু করুন'),
          ),
        ],
      ),
    );
  }
}
