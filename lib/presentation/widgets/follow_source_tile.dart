import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../domain/entities/news_source.dart';
import '../controllers/preferences_controller.dart';
import '../navigation/app_nav.dart';
import '../theme/app_palette.dart';
import 'source_avatar.dart';

/// Grid cell: logo, name, Follow — like Domoco's "Popular Account" grid.
class SourceGridTile extends StatelessWidget {
  const SourceGridTile({super.key, required this.source});
  final NewsSource source;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(Radii.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.md),
        onTap: () => AppNav.openSource(source.id),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.sm, Gap.md, Gap.sm, Gap.xs),
          child: Column(
            children: [
              SourceAvatar(source: source, size: 46),
              const SizedBox(height: Gap.sm),
              Text(
                source.nameBn,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: context.text.labelLarge?.copyWith(fontSize: 12.5),
              ),
              const Spacer(),
              FollowTextButton(sourceId: source.id),
            ],
          ),
        ),
      ),
    );
  }
}

class FollowTextButton extends StatelessWidget {
  const FollowTextButton({super.key, required this.sourceId});
  final String sourceId;

  @override
  Widget build(BuildContext context) {
    final prefs = Get.find<PreferencesController>();
    final p = context.palette;
    return Obx(() {
      final following = prefs.followedIds.contains(sourceId);
      return TextButton(
        onPressed: () => prefs.toggleFollow(sourceId),
        style: TextButton.styleFrom(
          foregroundColor: following ? p.inkFaint : p.link,
          minimumSize: const Size(48, 34),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(following ? 'ফলো করছেন' : 'ফলো', maxLines: 1),
      );
    });
  }
}

/// Pill Follow button for headers.
class FollowPillButton extends StatelessWidget {
  const FollowPillButton({super.key, required this.sourceId});
  final String sourceId;

  @override
  Widget build(BuildContext context) {
    final prefs = Get.find<PreferencesController>();
    final p = context.palette;
    return Obx(() {
      final following = prefs.followedIds.contains(sourceId);
      return AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 40,
        decoration: BoxDecoration(
          color: following ? p.muted : p.pill,
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(Radii.pill),
            onTap: () => prefs.toggleFollow(sourceId),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    following ? Icons.check_rounded : Icons.add_rounded,
                    size: 18,
                    color: following ? p.ink : p.onPill,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    following ? 'ফলো করছেন' : 'ফলো করুন',
                    style: TextStyle(
                      color: following ? p.ink : p.onPill,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}
