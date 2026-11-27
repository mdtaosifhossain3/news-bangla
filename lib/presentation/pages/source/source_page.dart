import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/bangla_format.dart';
import '../../controllers/feed_controller.dart';
import '../../navigation/app_nav.dart';
import '../../theme/app_palette.dart';
import '../../widgets/article_actions.dart';
import '../../widgets/article_cards.dart';
import '../../widgets/common.dart';
import '../../widgets/follow_source_tile.dart';
import '../../widgets/source_avatar.dart';

/// Portal profile (Domoco profile layout): avatar, stats, follow, articles.
class SourcePage extends StatelessWidget {
  const SourcePage({super.key, required this.sourceId});
  final String sourceId;

  @override
  Widget build(BuildContext context) {
    final feed = Get.find<FeedController>();
    final source = feed.sourceById(sourceId);
    final p = context.palette;

    if (source == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const StateMessage(
          icon: Icons.help_outline,
          title: 'সংবাদ মাধ্যম পাওয়া যায়নি',
        ),
      );
    }

    return Scaffold(
      body: Obx(() {
        final items = feed.bySource(sourceId);
        final status = feed.sourceStatus[sourceId];
        final categories = items.map((a) => a.category).toSet().length;
        final dayAgo = DateTime.now().toUtc().subtract(
          const Duration(hours: 24),
        );
        final today = items
            .where((a) => a.publishedAt?.isAfter(dayAgo) ?? false)
            .length;
        return CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              title: Text(source.nameBn),
              actions: [
                IconButton(
                  tooltip: 'ওয়েবসাইট',
                  onPressed: () =>
                      ArticleActions.openInBrowser(source.homepage),
                  icon: const Icon(Icons.language_rounded),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Gap.page,
                  Gap.sm,
                  Gap.page,
                  Gap.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SourceAvatar(source: source, size: 72),
                        const SizedBox(width: Gap.lg),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _Stat(
                                value: BanglaFormat.number(items.length),
                                label: 'খবর',
                              ),
                              _Stat(
                                value: BanglaFormat.number(categories),
                                label: 'বিভাগ',
                              ),
                              _Stat(
                                value: BanglaFormat.number(today),
                                label: 'আজ',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Gap.md),
                    Text(source.name, style: context.text.titleMedium),
                    if (source.description.isNotEmpty)
                      Text(source.description, style: context.text.bodySmall),
                    const SizedBox(height: Gap.lg),
                    Row(
                      children: [
                        Expanded(child: FollowPillButton(sourceId: source.id)),
                        const SizedBox(width: Gap.sm),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () =>
                                ArticleActions.openInBrowser(source.homepage),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(40),
                              foregroundColor: p.ink,
                              side: BorderSide(color: p.divider),
                              shape: const StadiumBorder(),
                            ),
                            child: const Text('ওয়েবসাইট', maxLines: 1),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: status == SourceStatus.loading
                    ? const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : StateMessage(
                        icon: Icons.cloud_off_rounded,
                        title: 'এই মাধ্যম থেকে খবর পাওয়া যায়নি',
                        message: feed.sourceErrors[sourceId]?.message,
                        actionLabel: 'আবার চেষ্টা',
                        onAction: feed.reload,
                      ),
              )
            else ...[
              const SliverToBoxAdapter(
                child: SectionHeader(title: 'সর্বশেষ খবর'),
              ),
              SliverList.builder(
                itemCount: items.length,
                itemBuilder: (_, i) => CompactArticleTile(
                  key: ValueKey(items[i].id),
                  article: items[i],
                  onTap: () => AppNav.openArticle(items[i]),
                ),
              ),
            ],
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
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.titleMedium,
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall,
          ),
        ],
      ),
    );
  }
}
