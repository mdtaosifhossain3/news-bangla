import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/error/failure.dart';
import '../../core/utils/bangla_format.dart';
import '../controllers/feed_controller.dart';
import '../theme/app_palette.dart';
import 'article_cards.dart';
import 'common.dart';

/// Sliver shown when there are no articles: skeletons while loading,
/// an error with retry if every source failed.
class FeedEmptyOrError extends StatelessWidget {
  const FeedEmptyOrError({
    super.key,
    required this.controller,
    this.compact = false,
  });

  final FeedController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final error = controller.blockingError.value;
      if (error != null && !controller.isRefreshing.value) {
        return SliverFillRemaining(
          hasScrollBody: false,
          child: StateMessage(
            icon: error is NetworkFailure
                ? Icons.wifi_off_rounded
                : Icons.cloud_off_rounded,
            title: error is NetworkFailure
                ? 'ইন্টারনেট সংযোগ নেই'
                : 'খবর লোড করা যায়নি',
            message: 'সংযোগ পরীক্ষা করে আবার চেষ্টা করুন',
            actionLabel: 'আবার চেষ্টা',
            onAction: controller.reload,
          ),
        );
      }
      return SliverList.builder(
        itemCount: 4,
        itemBuilder: (_, __) =>
            compact ? const CompactTileSkeleton() : const StoryCardSkeleton(),
      );
    });
  }
}

/// Thin progress line + "x/y" sources while a refresh is running.
class RefreshProgress extends StatelessWidget {
  const RefreshProgress({super.key});

  @override
  Widget build(BuildContext context) {
    final feed = Get.find<FeedController>();
    final p = context.palette;
    return Obx(() {
      if (!feed.isRefreshing.value || feed.articles.isEmpty) {
        return const SizedBox(height: 2);
      }
      final total = feed.sourceStatus.length;
      final done = feed.sourceStatus.values
          .where((s) => s == SourceStatus.loaded || s == SourceStatus.failed)
          .length;
      return Padding(
        padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.xs),
        child: Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: total == 0 ? null : done / total,
                  minHeight: 2,
                  color: p.accent,
                  backgroundColor: p.muted,
                ),
              ),
            ),
            const SizedBox(width: Gap.sm),
            Text(
              '${BanglaFormat.number(done)}/${BanglaFormat.number(total)} সূত্র',
              style: context.text.labelSmall,
            ),
          ],
        ),
      );
    });
  }
}
