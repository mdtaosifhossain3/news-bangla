import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../domain/entities/news_category.dart';
import '../../controllers/feed_controller.dart';
import '../../navigation/app_nav.dart';
import '../../widgets/article_cards.dart';
import '../../widgets/common.dart';
import '../../widgets/feed_states.dart';

class CategoryPage extends StatelessWidget {
  const CategoryPage({super.key, required this.category});
  final NewsCategory category;

  @override
  Widget build(BuildContext context) {
    final feed = Get.find<FeedController>();
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: feed.reload,
        child: Obx(() {
          final items = feed.byCategory(category);
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar(pinned: true, title: Text(category.labelBn)),
              const SliverToBoxAdapter(child: RefreshProgress()),
              if (items.isEmpty && feed.isRefreshing.value)
                FeedEmptyOrError(controller: feed, compact: true)
              else if (items.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: StateMessage(
                    icon: Icons.inbox_outlined,
                    title: 'এই বিভাগে এখনো খবর নেই',
                  ),
                )
              else
                SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (_, i) => CompactArticleTile(
                    key: ValueKey(items[i].id),
                    article: items[i],
                    onTap: () => AppNav.openArticle(items[i]),
                  ),
                ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: MediaQuery.paddingOf(context).bottom + 16,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
