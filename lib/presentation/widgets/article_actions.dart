import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utils/app_logger.dart';
import '../../domain/entities/article.dart';
import '../controllers/library_controller.dart';
import '../theme/app_palette.dart';
import 'app_toast.dart';

/// Side-effecting article actions shared by cards and the reader.
abstract final class ArticleActions {
  static Future<void> share(Article a) async {
    try {
      await SharePlus.instance.share(
        ShareParams(text: '${a.title}\n\n${a.url}', subject: a.title),
      );
    } catch (e) {
      AppLogger.error('Share failed', e);
      AppToast.error('শেয়ার করা যায়নি');
    }
  }

  static Future<void> openInBrowser(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) {
      AppToast.error('লিংকটি সঠিক নয়');
      return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) AppToast.error('ব্রাউজার খোলা যায়নি');
    } catch (e) {
      AppLogger.error('Launch failed', e);
      AppToast.error('ব্রাউজার খোলা যায়নি');
    }
  }
}

/// Bookmark toggle that stays in sync everywhere via [LibraryController].
class BookmarkButton extends StatelessWidget {
  const BookmarkButton({
    super.key,
    required this.article,
    this.size = 22,
    this.color,
  });

  final Article article;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final lib = Get.find<LibraryController>();
    final p = context.palette;
    return Obx(() {
      final saved = lib.bookmarkIds.contains(article.id);
      return IconButton(
        tooltip: saved ? 'সংরক্ষিত' : 'সংরক্ষণ করুন',
        visualDensity: VisualDensity.compact,
        onPressed: () => lib.toggleBookmark(article),
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: Icon(
            saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            key: ValueKey(saved),
            size: size,
            color: saved ? p.accent : (color ?? p.inkSoft),
          ),
        ),
      );
    });
  }
}
