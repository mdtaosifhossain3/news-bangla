import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/bangla_format.dart';
import '../../domain/entities/article.dart';
import '../controllers/feed_controller.dart';
import '../controllers/preferences_controller.dart';
import '../theme/app_palette.dart';
import 'article_actions.dart';
import 'common.dart';
import 'news_image.dart';
import 'source_avatar.dart';

/// "Story" card — the main feed item (Domoco story layout):
/// source row with Follow, headline, 16:9 photo with tag, action row.
class StoryCard extends StatelessWidget {
  const StoryCard({
    super.key,
    required this.article,
    required this.onTap,
    this.onSourceTap,
  });

  final Article article;
  final VoidCallback onTap;
  final VoidCallback? onSourceTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.page - 4, 0, Gap.page - 4, Gap.md),
      child: Material(
        color: p.card,
        borderRadius: BorderRadius.circular(Radii.lg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Radii.lg),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.md, Gap.lg, Gap.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SourceRow(article: article, onTap: onSourceTap),
                const SizedBox(height: Gap.sm),
                Text(
                  article.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleMedium,
                ),
                const SizedBox(height: Gap.md),
                NewsImage(
                  article: article,
                  overlay: Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(Gap.sm),
                      child: TagChip.category(article.category, onImage: true),
                    ),
                  ),
                ),
                _ActionRow(article: article),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Source avatar + name + time, with an inline Follow toggle.
class SourceRow extends StatelessWidget {
  const SourceRow({
    super.key,
    required this.article,
    this.onTap,
    this.showFollow = true,
  });

  final Article article;
  final VoidCallback? onTap;
  final bool showFollow;

  @override
  Widget build(BuildContext context) {
    final feed = Get.find<FeedController>();
    final prefs = Get.find<PreferencesController>();
    final source = feed.sourceById(article.sourceId);
    final p = context.palette;
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(Radii.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SourceAvatar(source: source, size: 30),
                  const SizedBox(width: Gap.sm),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          article.sourceName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.labelLarge?.copyWith(
                            fontSize: 13,
                          ),
                        ),
                        if (article.publishedAt != null)
                          Text(
                            BanglaFormat.timeAgo(article.publishedAt),
                            maxLines: 1,
                            style: context.text.labelSmall,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showFollow && source != null)
          Obx(() {
            final following = prefs.followedIds.contains(source.id);
            return TextButton(
              onPressed: () => prefs.toggleFollow(source.id),
              style: TextButton.styleFrom(
                foregroundColor: following ? p.inkFaint : p.link,
              ),
              child: Text(following ? 'অনুসরণ করছেন' : 'অনুসরণ'),
            );
          }),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.article});
  final Article article;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Icon(Icons.schedule_rounded, size: 14, color: p.inkFaint),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            BanglaFormat.readingTime(
              '${article.summary} ${article.contentHtml ?? ''}',
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.labelSmall,
          ),
        ),
        IconButton(
          tooltip: 'শেয়ার',
          visualDensity: VisualDensity.compact,
          onPressed: () => ArticleActions.share(article),
          icon: Icon(Icons.ios_share_rounded, size: 20, color: p.inkSoft),
        ),
        BookmarkButton(article: article),
      ],
    );
  }
}

/// Compact row: thumbnail + headline + meta. Used in lists.
class CompactArticleTile extends StatelessWidget {
  const CompactArticleTile({
    super.key,
    required this.article,
    required this.onTap,
    this.trailing,
  });

  final Article article;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final source = Get.find<FeedController>().sourceById(article.sourceId);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.page,
          vertical: Gap.sm + 2,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 108,
              child: NewsImage(
                article: article,
                aspectRatio: 4 / 3,
                borderRadius: BorderRadius.circular(Radii.sm),
              ),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      SourceAvatar(source: source, size: 16),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          article.sourceName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.labelMedium,
                        ),
                      ),
                      if (article.publishedAt != null) ...[
                        Text('  •  ', style: context.text.labelSmall),
                        Text(
                          BanglaFormat.timeAgo(article.publishedAt),
                          maxLines: 1,
                          style: context.text.labelSmall,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

/// Carousel card for the trending strip.
class FeaturedCard extends StatelessWidget {
  const FeaturedCard({
    super.key,
    required this.article,
    required this.onTap,
    this.width = 264,
  });

  final Article article;
  final VoidCallback onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      width: width,
      child: Material(
        color: p.card,
        borderRadius: BorderRadius.circular(Radii.lg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Radii.lg),
          child: Padding(
            padding: const EdgeInsets.all(Gap.sm + 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NewsImage(
                  article: article,
                  aspectRatio: 4 / 3,
                  overlay: Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(Gap.sm),
                      child: TagChip.category(article.category, onImage: true),
                    ),
                  ),
                ),
                const SizedBox(height: Gap.sm + 2),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    article.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleSmall,
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 2),
                  child: Text(
                    '${article.sourceName}  •  ${BanglaFormat.timeAgo(article.publishedAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.labelSmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Skeletons ───────────────────────────────────────────────────────────────

class StoryCardSkeleton extends StatelessWidget {
  const StoryCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.page - 4, 0, Gap.page - 4, Gap.md),
      child: Container(
        padding: const EdgeInsets.all(Gap.lg),
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.circular(Radii.lg),
        ),
        child: const Skeleton(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SkeletonBox(width: 30, height: 30, radius: 15),
                  SizedBox(width: 8),
                  SkeletonBox(width: 110),
                ],
              ),
              SizedBox(height: 14),
              SkeletonBox(height: 14),
              SizedBox(height: 8),
              SkeletonBox(width: 200, height: 14),
              SizedBox(height: 14),
              AspectRatio(
                aspectRatio: 16 / 9,
                child: SkeletonBox(radius: Radii.md),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CompactTileSkeleton extends StatelessWidget {
  const CompactTileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: Gap.page, vertical: Gap.sm + 2),
      child: Skeleton(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(width: 108, height: 81, radius: Radii.sm),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(height: 13),
                  SizedBox(height: 8),
                  SkeletonBox(height: 13),
                  SizedBox(height: 8),
                  SkeletonBox(width: 90, height: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
