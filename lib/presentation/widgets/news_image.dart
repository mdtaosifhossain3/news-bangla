import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../domain/entities/article.dart';
import '../controllers/feed_controller.dart';
import '../theme/app_palette.dart';

/// The single way the app renders article pictures.
///
/// * **Never breaks layout**: the box is sized by [aspectRatio], the image is
///   `BoxFit.cover`-cropped into it, so odd source dimensions can't overflow.
/// * **Right resolution**: decodes at (box width × device pixel ratio) via
///   `memCacheWidth`, so a 4000px original doesn't cost 60 MB of RAM or jank.
/// * **Cached** on disk and in memory; fades in quickly.
/// * **Lazy fallback**: items without a feed image resolve an OG image only
///   when this widget is actually built (i.e. scrolled into view).
/// * **Graceful failure**: a branded placeholder instead of a broken icon.
class NewsImage extends StatefulWidget {
  const NewsImage({
    super.key,
    required this.article,
    this.aspectRatio = 16 / 9,
    this.borderRadius = const BorderRadius.all(Radius.circular(Radii.md)),
    this.overlay,
    this.heroTag,
  });

  final Article article;
  final double aspectRatio;
  final BorderRadius borderRadius;
  final Widget? overlay;
  final Object? heroTag;

  @override
  State<NewsImage> createState() => _NewsImageState();
}

class _NewsImageState extends State<NewsImage> {
  String? _url;
  bool _resolving = false;

  FeedController get _feed => Get.find<FeedController>();

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didUpdateWidget(NewsImage old) {
    super.didUpdateWidget(old);
    if (old.article.id != widget.article.id ||
        old.article.imageUrl != widget.article.imageUrl) {
      _init();
    }
  }

  void _init() {
    _url = _feed.knownImage(widget.article);
    _resolving = false;
    if (_url == null && !widget.article.hasImage) {
      _resolving = true;
      final id = widget.article.id;
      _feed.resolveImage(widget.article).then((url) {
        if (!mounted || widget.article.id != id) return;
        setState(() {
          _url = url;
          _resolving = false;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    Widget child = LayoutBuilder(
      builder: (context, constraints) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 400.0;
        final cacheWidth = (width * dpr).round().clamp(64, 1080);
        final url = _url;

        if (url == null) {
          return _resolving
              ? ColoredBox(color: palette.muted)
              : _Fallback(article: widget.article);
        }
        return CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          memCacheWidth: cacheWidth,
          maxWidthDiskCache: 1080,
          fadeInDuration: const Duration(milliseconds: 150),
          fadeOutDuration: Duration.zero,
          filterQuality: FilterQuality.medium,
          placeholder: (_, __) => ColoredBox(color: palette.muted),
          errorWidget: (_, __, ___) => _Fallback(article: widget.article),
        );
      },
    );

    if (widget.overlay != null) {
      child = Stack(fit: StackFit.expand, children: [child, widget.overlay!]);
    }
    child = ClipRRect(borderRadius: widget.borderRadius, child: child);
    if (widget.heroTag != null) {
      child = Hero(tag: widget.heroTag!, child: child);
    }
    return AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: RepaintBoundary(child: child),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.article});
  final Article article;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final source = Get.find<FeedController>().sourceById(article.sourceId);
    final brand = source != null ? Color(source.brandColor) : palette.inkFaint;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            brand.withValues(alpha: 0.18),
            brand.withValues(alpha: 0.06),
          ],
        ),
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.newspaper_rounded,
                  color: brand.withValues(alpha: 0.6),
                  size: 28,
                ),
                if (source != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    source.nameBn,
                    style: TextStyle(
                      color: brand.withValues(alpha: 0.75),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
