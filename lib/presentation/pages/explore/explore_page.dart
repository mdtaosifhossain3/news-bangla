import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/bangla_format.dart';
import '../../../domain/entities/news_category.dart';
import '../../controllers/feed_controller.dart';
import '../../navigation/app_nav.dart';
import '../../theme/app_palette.dart';
import '../../widgets/common.dart';
import '../../widgets/follow_source_tile.dart';

/// Browse by category and discover portals.
class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});

  static const Map<NewsCategory, IconData> icons = {
    NewsCategory.national: Icons.flag_outlined,
    NewsCategory.politics: Icons.account_balance_outlined,
    NewsCategory.international: Icons.public_rounded,
    NewsCategory.economy: Icons.trending_up_rounded,
    NewsCategory.sports: Icons.sports_cricket_outlined,
    NewsCategory.entertainment: Icons.movie_outlined,
    NewsCategory.technology: Icons.memory_rounded,
    NewsCategory.lifestyle: Icons.spa_outlined,
    NewsCategory.health: Icons.health_and_safety_outlined,
    NewsCategory.education: Icons.school_outlined,
    NewsCategory.opinion: Icons.forum_outlined,
    NewsCategory.others: Icons.grid_view_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final feed = Get.find<FeedController>();
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Gap.page, Gap.md, Gap.page, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('এক্সপ্লোর', style: context.text.headlineSmall),
                  const SizedBox(height: Gap.md),
                  const SearchBarButton(onTap: AppNav.openSearch),
                ],
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SectionHeader(title: 'জনপ্রিয় বিভাগ')),
        Obx(() {
          final cats =
              NewsCategory.values
                  .where((c) => feed.countForCategory(c) > 0)
                  .toList()
                ..sort((a, b) {
                  // "Others" is a catch-all; keep it last.
                  if (a == NewsCategory.others) return 1;
                  if (b == NewsCategory.others) return -1;
                  return feed
                      .countForCategory(b)
                      .compareTo(feed.countForCategory(a));
                });
          if (cats.isEmpty) {
            return const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(Gap.page),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            );
          }
          return SliverList.builder(
            itemCount: cats.length,
            itemBuilder: (_, i) => _CategoryTile(
              category: cats[i],
              icon: icons[cats[i]]!,
              count: feed.countForCategory(cats[i]),
            ),
          );
        }),
        const SliverToBoxAdapter(
          child: SectionHeader(
            title: 'সংবাদ মাধ্যম',
            action: 'ব্যবস্থাপনা',
            onAction: AppNav.openManageSources,
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.page - 4),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 130,
              mainAxisExtent: 148,
              crossAxisSpacing: Gap.sm,
              mainAxisSpacing: Gap.sm,
            ),
            itemCount: feed.allSources.length,
            itemBuilder: (_, i) => SourceGridTile(source: feed.allSources[i]),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Gap.xxl)),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.icon,
    required this.count,
  });

  final NewsCategory category;
  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: () => AppNav.openCategory(category),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.page,
          vertical: Gap.sm,
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(Radii.sm),
              ),
              child: Icon(icon, color: p.ink, size: 22),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(category.labelBn, style: context.text.titleSmall),
                  Text(
                    '${category.labelEn} • ${BanglaFormat.number(count)}টি খবর',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
            Text(
              'দেখুন',
              style: context.text.labelLarge?.copyWith(
                color: p.link,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
