import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:get/get.dart';

import '../../../core/services/speech_service.dart';
import '../../../core/utils/bangla_format.dart';
import '../../../core/utils/html_text.dart';
import '../../../data/image/image_url_normalizer.dart';
import '../../../domain/entities/article.dart';
import '../../controllers/feed_controller.dart';
import '../../controllers/preferences_controller.dart';
import '../../navigation/app_nav.dart';
import '../../theme/app_palette.dart';
import '../../widgets/article_actions.dart';
import '../../widgets/article_cards.dart';
import '../../widgets/common.dart';
import '../../widgets/news_image.dart';

class ArticlePage extends StatefulWidget {
  const ArticlePage({super.key, required this.article});
  final Article article;

  @override
  State<ArticlePage> createState() => _ArticlePageState();
}

class _ArticlePageState extends State<ArticlePage> {
  final _feed = Get.find<FeedController>();
  final _prefs = Get.find<PreferencesController>();
  final _speech = Get.find<SpeechService>();

  late final String? _bodyHtml = _cleanBody(widget.article);
  late final List<Article> _related = _feed
      .byCategory(widget.article.category)
      .where((a) => a.id != widget.article.id)
      .take(5)
      .toList();

  Article get a => widget.article;

  @override
  void dispose() {
    if (_speech.speakingId.value == a.id) _speech.stop();
    super.dispose();
  }

  /// Removes the lead image if it duplicates the hero and drops empty markup.
  static String? _cleanBody(Article a) {
    var html = a.contentHtml;
    if (html == null || HtmlText.toPlain(html).length < 40) return null;
    final firstImg = RegExp(
      r'''<img[^>]+?src\s*=\s*["']([^"']+)["'][^>]*>''',
      caseSensitive: false,
    ).firstMatch(html);
    if (firstImg != null &&
        ImageUrlNormalizer.normalize(firstImg.group(1), baseUrl: a.url) ==
            a.imageUrl) {
      html = html.replaceFirst(firstImg.group(0)!, '');
    }
    return html;
  }

  String get _speechText =>
      '${a.title}। ${_bodyHtml != null ? HtmlText.toPlain(_bodyHtml) : a.summary}';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: p.card,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            stretch: true,
            backgroundColor: p.card,
            surfaceTintColor: Colors.transparent,
            // Height follows the 16:9 image exactly — never crops oddly.
            expandedHeight: width * 9 / 16,
            leading: _CircleAction(
              icon: Icons.arrow_back_rounded,
              onTap: Get.back,
            ),
            actions: [
              _CircleAction(
                icon: Icons.ios_share_rounded,
                onTap: () => ArticleActions.share(a),
              ),
              const SizedBox(width: 8),
              _CircleBookmark(article: a),
              const SizedBox(width: 12),
            ],
            // Missing images resolve lazily or show the branded fallback.
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [StretchMode.zoomBackground],
              background: NewsImage(
                article: a,
                borderRadius: BorderRadius.zero,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Gap.page, Gap.xl, Gap.page, 0),
              child: Obx(() {
                final scale = _prefs.textScale.value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        GestureDetector(
                          onTap: () => AppNav.openCategory(a.category),
                          child: TagChip.category(a.category),
                        ),
                        if (a.publishedAt != null)
                          TagChip(
                            label: BanglaFormat.fullDate(
                              a.publishedAt!,
                              withTime: true,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: Gap.md),
                    Text(
                      a.title,
                      style: context.text.headlineSmall?.copyWith(
                        fontSize: 22 * scale,
                      ),
                    ),
                    const SizedBox(height: Gap.md),
                    SourceRow(
                      article: a,
                      onTap: () => AppNav.openSource(a.sourceId),
                    ),
                    if (a.author != null && a.author != a.sourceName) ...[
                      const SizedBox(height: 4),
                      Text(
                        'লিখেছেন: ${a.author}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.labelMedium,
                      ),
                    ],
                    const SizedBox(height: Gap.lg),
                    _ListenBar(
                      id: a.id,
                      text: _speechText,
                      readingTime: BanglaFormat.readingTime(_speechText),
                    ),
                    const SizedBox(height: Gap.lg),
                    Divider(color: p.divider, height: 1),
                    const SizedBox(height: Gap.lg),
                    if (a.summary.isNotEmpty && _bodyHtml == null)
                      Text(
                        a.summary,
                        style: context.text.bodyLarge?.copyWith(
                          fontSize: 17 * scale,
                        ),
                      )
                    else if (_bodyHtml != null)
                      _Body(html: _bodyHtml, scale: scale, baseUrl: a.url),
                    const SizedBox(height: Gap.xl),
                    _ReadOriginal(url: a.url, partial: _bodyHtml == null),
                  ],
                );
              }),
            ),
          ),
          if (_related.isNotEmpty) ...[
            const SliverToBoxAdapter(child: SizedBox(height: Gap.lg)),
            const SliverToBoxAdapter(child: SectionHeader(title: 'আরও পড়ুন')),
            SliverList.builder(
              itemCount: _related.length,
              itemBuilder: (_, i) => CompactArticleTile(
                article: _related[i],
                onTap: () => AppNav.openArticle(_related[i]),
              ),
            ),
          ],
          SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.paddingOf(context).bottom + Gap.xxl,
            ),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.html, required this.scale, required this.baseUrl});
  final String html;
  final double scale;
  final String baseUrl;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final width = MediaQuery.sizeOf(context).width - Gap.page * 2;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Html(
      data: html,
      shrinkWrap: true,
      doNotRenderTheseTags: const {
        'script',
        'style',
        'iframe',
        'noscript',
        'form',
        'button',
        'input',
        'svg',
      },
      onLinkTap: (url, _, __) {
        if (url != null) ArticleActions.openInBrowser(url);
      },
      extensions: [
        // Our own image renderer: normalized URL, cached, decoded at screen
        // width, full width with natural aspect, failures collapse silently.
        TagExtension(
          tagsToExtend: const {'img'},
          builder: (ctx) {
            final src = ImageUrlNormalizer.normalize(
              ctx.attributes['data-src'] ?? ctx.attributes['src'],
              baseUrl: baseUrl,
            );
            if (src == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: Gap.sm),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Radii.sm),
                child: CachedNetworkImage(
                  imageUrl: src,
                  width: width,
                  fit: BoxFit.fitWidth,
                  memCacheWidth: (width * dpr).round().clamp(64, 1080),
                  placeholder: (_, __) => AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ColoredBox(color: p.muted),
                  ),
                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            );
          },
        ),
      ],
      style: {
        'body': Style(
          margin: Margins.zero,
          padding: HtmlPaddings.zero,
          fontSize: FontSize(17 * scale),
          lineHeight: const LineHeight(1.75),
          color: p.ink,
          fontFamily: 'Poppins',
        ),
        'p': Style(margin: Margins.only(bottom: 14)),
        'a': Style(color: p.link, textDecoration: TextDecoration.none),
        'h1, h2, h3, h4': Style(
          fontWeight: FontWeight.w700,
          fontSize: FontSize(19 * scale),
          margin: Margins.only(top: 8, bottom: 8),
        ),
        'figure': Style(margin: Margins.zero, padding: HtmlPaddings.zero),
        'figcaption': Style(
          fontSize: FontSize(13),
          color: p.inkSoft,
          margin: Margins.only(bottom: 12),
        ),
        'blockquote': Style(
          margin: Margins.symmetric(vertical: 10),
          padding: HtmlPaddings.only(left: 14),
          border: Border(left: BorderSide(color: p.accent, width: 3)),
          color: p.inkSoft,
          fontStyle: FontStyle.italic,
        ),
        // Wide tables/code would overflow; let them wrap at page width.
        'table': Style(width: Width(width)),
        'pre': Style(whiteSpace: WhiteSpace.normal),
      },
    );
  }
}

class _ListenBar extends StatelessWidget {
  const _ListenBar({
    required this.id,
    required this.text,
    required this.readingTime,
  });
  final String id;
  final String text;
  final String readingTime;

  @override
  Widget build(BuildContext context) {
    final speech = Get.find<SpeechService>();
    final p = context.palette;
    return Obx(() {
      final playing = speech.speakingId.value == id;
      return Material(
        color: p.muted,
        borderRadius: BorderRadius.circular(Radii.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.md),
          onTap: () => speech.toggle(id, text),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Gap.md,
              vertical: Gap.sm + 2,
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: p.pill,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                    color: p.onPill,
                    size: 20,
                  ),
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Text(
                    playing ? 'পড়ে শোনানো হচ্ছে…' : 'খবরটি শুনুন',
                    style: context.text.titleSmall,
                  ),
                ),
                Text(readingTime, style: context.text.labelMedium),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _ReadOriginal extends StatelessWidget {
  const _ReadOriginal({required this.url, required this.partial});
  final String url;
  final bool partial;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Gap.lg),
      decoration: BoxDecoration(
        color: p.muted,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            partial ? 'সংবাদ মাধ্যম শুধু সারাংশ দিয়েছে' : 'মূল প্রতিবেদন',
            style: context.text.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            partial
                ? 'সম্পূর্ণ খবরটি পড়তে মূল ওয়েবসাইটে যান'
                : 'ছবি, ভিডিও ও মন্তব্যসহ মূল সাইটে দেখুন',
            style: context.text.bodySmall,
          ),
          const SizedBox(height: Gap.md),
          FilledButton.icon(
            onPressed: () => ArticleActions.openInBrowser(url),
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('পুরো খবর পড়ুন'),
          ),
        ],
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.black.withValues(alpha: 0.38),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}

class _CircleBookmark extends StatelessWidget {
  const _CircleBookmark({required this.article});
  final Article article;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.black.withValues(alpha: 0.38),
        shape: const CircleBorder(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: BookmarkButton(
            article: article,
            size: 20,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
