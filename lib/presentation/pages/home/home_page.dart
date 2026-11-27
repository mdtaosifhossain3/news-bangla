import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/app_info.dart';
import '../../../core/utils/bangla_format.dart';
import '../../../domain/entities/article.dart';
import '../../../domain/entities/news_category.dart';
import '../../controllers/feed_controller.dart';
import '../../navigation/app_nav.dart';
import '../../theme/app_palette.dart';
import '../../widgets/article_cards.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/common.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/feed_states.dart';
import '../../widgets/text_tabs.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _feed = Get.find<FeedController>();

  /// The tab's primary controller (owned by the shell), so re-tapping the
  /// Home tab also scrolls to top.
  ScrollController get _scroll => PrimaryScrollController.of(context);

  /// null = "সব খবর" (all), otherwise a category tab.
  NewsCategory? _tab;

  void _selectTab(NewsCategory? c) {
    if (c == _tab) {
      _scrollToTop();
      return;
    }
    setState(() => _tab = c);
    if (_scroll.hasClients && _scroll.offset > 160) _scroll.jumpTo(160);
  }

  void _scrollToTop() {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return RefreshIndicator(
      onRefresh: _feed.reload,
      color: p.ink,
      backgroundColor: p.card,

      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(child: _Header(onLogoTap: _scrollToTop)),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabsHeader(
              color: p.canvas,
              child: Obx(() {
                // Fixed enum order (not by count) so tabs don't jump while loading.
                final tabs = NewsCategory.values
                    .where(
                      (c) =>
                          c != NewsCategory.others &&
                          _feed.countForCategory(c) >= 3,
                    )
                    .toList();
                return TextTabs<NewsCategory?>(
                  values: [null, ...tabs],
                  selected: _tab,
                  label: (c) => c?.labelBn ?? 'সব খবর',
                  onSelected: _selectTab,
                );
              }),
            ),
          ),
          const SliverToBoxAdapter(child: RefreshProgress()),
          Obx(() => _content(context)),
          const SliverToBoxAdapter(child: SizedBox(height: Gap.xxl)),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    final all = _feed.articles;
    if (all.isEmpty) {
      return FeedEmptyOrError(controller: _feed);
    }
    final List<Article> items = _tab == null ? all : _feed.byCategory(_tab!);
    final trending = _tab == null ? _feed.trending() : const <Article>[];

    return SliverMainAxisGroup(
      slivers: [
        if (trending.isNotEmpty) ...[
          const SliverToBoxAdapter(child: SectionHeader(title: 'ট্রেন্ডিং')),
          SliverToBoxAdapter(child: _TrendingStrip(items: trending)),
          const SliverToBoxAdapter(child: SectionHeader(title: 'সর্বশেষ')),
        ] else
          const SliverToBoxAdapter(child: SizedBox(height: Gap.sm)),
        if (items.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(top: 60),
              child: StateMessage(
                icon: Icons.inbox_outlined,
                title: 'এই বিভাগে এখনো খবর নেই',
              ),
            ),
          )
        else
          SliverList.builder(
            itemCount: items.length,
            itemBuilder: (_, i) {
              final a = items[i];
              return StoryCard(
                key: ValueKey(a.id),
                article: a,
                onTap: () => AppNav.openArticle(a),
                onSourceTap: () => AppNav.openSource(a.sourceId),
              );
            },
          ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onLogoTap});
  final VoidCallback onLogoTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Gap.page,
          Gap.md,
          Gap.page - 8,
          Gap.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: onLogoTap,
                  child: const AppLogo(size: 38),
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppInfo.name,
                        style: context.text.titleLarge?.copyWith(height: 1.2),
                      ),
                      Text(
                        BanglaFormat.fullDate(DateTime.now().toUtc()),
                        style: context.text.labelMedium,
                      ),
                    ],
                  ),
                ),
                const NotificationBell(),
              ],
            ),
            const SizedBox(height: Gap.lg),
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: SearchBarButton(onTap: AppNav.openSearch),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendingStrip extends StatelessWidget {
  const _TrendingStrip({required this.items});
  final List<Article> items;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // 4:3 image (244w → 183h) + paddings + 2-line title + meta
      height: 278,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: Gap.page - 4),
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: Gap.md),
        itemBuilder: (_, i) => FeaturedCard(
          key: ValueKey(items[i].id),
          article: items[i],
          onTap: () => AppNav.openArticle(items[i]),
        ),
      ),
    );
  }
}

class _TabsHeader extends SliverPersistentHeaderDelegate {
  _TabsHeader({required this.child, required this.color});
  final Widget child;
  final Color color;

  static const double _h = 50;

  @override
  double get minExtent => _h;
  @override
  double get maxExtent => _h;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ColoredBox(
      color: color,
      child: SafeArea(bottom: false, top: false, child: child),
    );
  }

  @override
  bool shouldRebuild(_TabsHeader old) =>
      old.child != child || old.color != color;
}
