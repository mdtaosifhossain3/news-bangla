import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/bangla_format.dart';
import '../../controllers/feed_controller.dart';
import '../../controllers/preferences_controller.dart';
import '../../navigation/app_nav.dart';
import '../../theme/app_palette.dart';
import '../../widgets/source_avatar.dart';

/// All portals with follow switches and live load status.
class ManageSourcesPage extends StatelessWidget {
  const ManageSourcesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final feed = Get.find<FeedController>();
    final prefs = Get.find<PreferencesController>();
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(
        title: const Text('সংবাদ মাধ্যম'),
        actions: [
          Obx(
            () => feed.isRefreshing.value
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    tooltip: 'রিফ্রেশ',
                    onPressed: feed.reload,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
          ),
        ],
      ),
      body: Obx(() {
        // Touch reactive state so the list updates live.
        prefs.followedIds.length;
        feed.sourceStatus.length;
        feed.articles.length;
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: Gap.xxl),
          itemCount: feed.allSources.length,
          separatorBuilder: (_, __) =>
              Divider(height: 1, indent: 76, color: p.divider),
          itemBuilder: (_, i) {
            final s = feed.allSources[i];
            final status = feed.sourceStatus[s.id];
            final count = feed.countForSource(s.id);
            final String subtitle = switch (status) {
              SourceStatus.loading => 'লোড হচ্ছে…',
              SourceStatus.failed =>
                'লোড হয়নি — ${feed.sourceErrors[s.id]?.message ?? ''}',
              _ => '${BanglaFormat.number(count)}টি খবর',
            };
            return ListTile(
              onTap: () => AppNav.openSource(s.id),
              leading: SourceAvatar(source: s, size: 42),
              title: Text(
                s.nameBn,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodySmall?.copyWith(
                  color: status == SourceStatus.failed ? p.danger : null,
                ),
              ),
              trailing: Switch(
                value: prefs.followedIds.contains(s.id),
                onChanged: (_) => prefs.toggleFollow(s.id),
              ),
            );
          },
        );
      }),
    );
  }
}
