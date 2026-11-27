import 'dart:convert';
import 'dart:typed_data';

import 'package:xml/xml.dart';

import '../../core/utils/date_parser.dart';
import '../../core/utils/html_text.dart';
import '../../domain/entities/article.dart';
import '../../domain/entities/news_category.dart';
import '../../domain/services/category_classifier.dart';
import '../image/image_url_normalizer.dart';

/// Plain-data input so it can be sent to a background isolate.
class FeedParseRequest {
  const FeedParseRequest({
    required this.bytes,
    required this.sourceId,
    required this.sourceName,
    required this.homepage,
    this.defaultCategory,
    this.maxItems = 50,
  });

  final Uint8List bytes;
  final String sourceId;
  final String sourceName;
  final String homepage;
  final NewsCategory? defaultCategory;
  final int maxItems;
}

/// Parses RSS 2.0, RSS 1.0 (RDF) and Atom into [Article]s.
///
/// Designed to run inside `Isolate.run` — no Flutter or platform dependencies —
/// so XML/HTML parsing never blocks the UI thread.
class RssParser {
  const RssParser({this.classifier = const CategoryClassifier()});

  final CategoryClassifier classifier;

  /// Throws [FormatException] if the document is not a feed.
  List<Article> parse(FeedParseRequest req) {
    final doc = _parseXml(req.bytes);
    final root = doc.rootElement;
    final isAtom = root.name.local == 'feed';
    final entries = isAtom
        ? root.findAllElements('entry', namespace: '*')
        : root.findAllElements('item', namespace: '*');

    final seen = <String>{};
    final out = <Article>[];
    for (final item in entries) {
      if (out.length >= req.maxItems) break;
      final article = isAtom ? _fromAtom(item, req) : _fromRssItem(item, req);
      if (article != null && seen.add(article.id)) out.add(article);
    }
    if (out.isEmpty && entries.isEmpty) {
      throw const FormatException('No <item> or <entry> elements');
    }
    return out;
  }

  // ── Document ──────────────────────────────────────────────────────────────

  XmlDocument _parseXml(Uint8List bytes) {
    var text = utf8.decode(bytes, allowMalformed: true);
    // Strip BOM / junk before the first tag; XmlDocument rejects it.
    final start = text.indexOf('<');
    if (start > 0) text = text.substring(start);
    try {
      return XmlDocument.parse(text);
    } on XmlException {
      // Some CDNs (e.g. Cloudflare) append a <script> after the closing root
      // tag, which makes the document invalid. Cut everything after it.
      final trimmed = _trimAfterRoot(text);
      if (trimmed.length < text.length) {
        try {
          return XmlDocument.parse(trimmed);
        } on XmlException {
          text = trimmed;
        }
      }
      // Common publisher bugs: control chars and bare ampersands.
      final cleaned = text
          .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '')
          .replaceAll(
            RegExp(r'&(?!(?:[a-zA-Z]+|#\d+|#x[0-9a-fA-F]+);)'),
            '&amp;',
          );
      return XmlDocument.parse(cleaned);
    }
  }

  static String _trimAfterRoot(String text) {
    for (final end in const ['</rss>', '</feed>', '</rdf:RDF>']) {
      final i = text.lastIndexOf(end);
      if (i > 0) return text.substring(0, i + end.length);
    }
    return text;
  }

  // ── RSS 2.0 / RDF ─────────────────────────────────────────────────────────

  Article? _fromRssItem(XmlElement item, FeedParseRequest req) {
    final title = HtmlText.toPlain(_text(item, 'title'));
    var link = _text(item, 'link');
    if (link.isEmpty) {
      final guid = item.getElement('guid');
      if (guid != null && guid.getAttribute('isPermaLink') != 'false') {
        link = guid.innerText.trim();
      }
    }
    if (title.isEmpty || link.isEmpty) return null;

    final description = _text(item, 'description');
    final encoded = _childByLocal(item, 'encoded')?.innerText.trim() ?? '';
    final categories = item.childElements
        .where((e) => e.name.local == 'category')
        .map((e) => e.innerText.trim())
        .where((c) => c.isNotEmpty)
        .toList();

    return _build(
      req: req,
      title: title,
      link: link,
      descriptionHtml: description,
      contentHtml: encoded,
      published: _firstText(item, const [
        'pubDate',
        'date',
        'published',
        'updated',
      ]),
      author: _authorName(item),
      categories: categories,
      image: _imageFromItem(item, [encoded, description], req.homepage),
    );
  }

  // ── Atom ──────────────────────────────────────────────────────────────────

  Article? _fromAtom(XmlElement entry, FeedParseRequest req) {
    final title = HtmlText.toPlain(_text(entry, 'title'));
    final links = entry.childElements.where((e) => e.name.local == 'link');
    final alt = links.firstWhere(
      (l) => (l.getAttribute('rel') ?? 'alternate') == 'alternate',
      orElse: () => links.isEmpty ? XmlElement(XmlName('x')) : links.first,
    );
    final link = alt.getAttribute('href')?.trim() ?? '';
    if (title.isEmpty || link.isEmpty) return null;

    final summary = _text(entry, 'summary');
    final content = _text(entry, 'content');
    final author = _childByLocal(
      entry,
      'author',
    )?.getElement('name')?.innerText.trim();
    final categories = entry.childElements
        .where((e) => e.name.local == 'category')
        .map((e) => e.getAttribute('label') ?? e.getAttribute('term') ?? '')
        .where((c) => c.isNotEmpty)
        .toList();

    return _build(
      req: req,
      title: title,
      link: link,
      descriptionHtml: summary,
      contentHtml: content,
      published: _firstText(entry, const ['published', 'updated']),
      author: author,
      categories: categories,
      image: _imageFromItem(entry, [content, summary], req.homepage),
    );
  }

  // ── Assembly ──────────────────────────────────────────────────────────────

  Article _build({
    required FeedParseRequest req,
    required String title,
    required String link,
    required String descriptionHtml,
    required String contentHtml,
    required String published,
    required String? author,
    required List<String> categories,
    required String? image,
  }) {
    final url = canonicalUrl(link);
    final descText = HtmlText.toPlain(descriptionHtml);
    final contentText = HtmlText.toPlain(contentHtml);

    // Prefer the richer body; many feeds put the full article in <description>.
    String? body;
    if (contentText.length > descText.length + 40) {
      body = contentHtml;
    } else if (descText.length > 280 && descriptionHtml.contains('<')) {
      body = descriptionHtml;
    }

    var summary = descText.isNotEmpty ? descText : contentText;
    if (summary == title) summary = '';

    return Article(
      id: articleIdFor(url),
      title: title,
      url: url,
      sourceId: req.sourceId,
      sourceName: req.sourceName,
      category: classifier.classify(
        feedCategories: categories,
        url: url,
        sourceDefault: req.defaultCategory,
      ),
      summary: HtmlText.excerpt(summary, maxChars: 320),
      contentHtml: body,
      imageUrl: image,
      publishedAt: FeedDateParser.parse(published),
      author: (author == null || author.trim().isEmpty) ? null : author.trim(),
      tags: categories.take(6).toList(growable: false),
    );
  }

  // ── Images ────────────────────────────────────────────────────────────────

  static final _imgSrc = RegExp(
    r'''<img[^>]+?(?:data-src|src)\s*=\s*["']([^"']+)["']''',
    caseSensitive: false,
  );

  String? _imageFromItem(
    XmlElement item,
    List<String> htmlBodies,
    String base,
  ) {
    final candidates = <String?>[];

    // media:content / media:thumbnail (possibly inside media:group), largest first.
    final media =
        <XmlElement>[
          ...item.childElements,
          ...?_childByLocal(item, 'group')?.childElements,
        ].where(
          (e) =>
              (e.name.local == 'content' || e.name.local == 'thumbnail') &&
              e.getAttribute('url') != null &&
              _looksLikeImage(e),
        );
    final sorted = media.toList()
      ..sort((a, b) => _width(b).compareTo(_width(a)));
    candidates.addAll(sorted.map((e) => e.getAttribute('url')));

    // <enclosure type="image/…">
    for (final e in item.childElements.where(
      (e) => e.name.local == 'enclosure',
    )) {
      final type = e.getAttribute('type') ?? '';
      if (type.isEmpty || type.startsWith('image')) {
        candidates.add(e.getAttribute('url'));
      }
    }

    // <image>url</image> or <image url="">
    final img = _childByLocal(item, 'image');
    if (img != null) {
      candidates.add(
        img.getAttribute('url') ??
            img.getAttribute('href') ??
            _childByLocal(img, 'url')?.innerText ??
            img.innerText,
      );
    }

    // First <img> in the HTML bodies.
    for (final html in htmlBodies) {
      final m = _imgSrc.firstMatch(html);
      if (m != null) candidates.add(m.group(1));
    }

    for (final c in candidates) {
      final normalized = ImageUrlNormalizer.normalize(c, baseUrl: base);
      if (normalized != null) return normalized;
    }
    return null;
  }

  bool _looksLikeImage(XmlElement e) {
    final medium = e.getAttribute('medium');
    if (medium != null) return medium == 'image';
    final type = e.getAttribute('type');
    if (type != null) return type.startsWith('image');
    return true; // media:thumbnail and untyped media:content are images in practice
  }

  int _width(XmlElement e) => int.tryParse(e.getAttribute('width') ?? '') ?? 0;

  // ── XML helpers ───────────────────────────────────────────────────────────

  XmlElement? _childByLocal(XmlElement parent, String local) {
    for (final c in parent.childElements) {
      if (c.name.local == local) return c;
    }
    return null;
  }

  String _text(XmlElement parent, String local) =>
      _childByLocal(parent, local)?.innerText.trim() ?? '';

  /// `<dc:creator>Name</dc:creator>`, `<author>email (Name)</author>` or
  /// `<atom:author><atom:name>Name</atom:name><atom:uri>…</atom:uri></atom:author>`.
  /// Reading innerText of the last form would glue name + uri together.
  String? _authorName(XmlElement item) {
    for (final local in const ['creator', 'author']) {
      final el = _childByLocal(item, local);
      if (el == null) continue;
      final name = _childByLocal(el, 'name');
      var text = (name ?? el).innerText.trim();
      // RSS 2.0 "email (Name)" form.
      final paren = RegExp(r'\(([^)]+)\)\s*$').firstMatch(text);
      if (text.contains('@') && paren != null) text = paren.group(1)!.trim();
      // Some feeds put a bare label like "লেখা:" ("Written by:") here.
      text = text.replaceFirst(RegExp(r'[:：]\s*$'), '').trim();
      if (_authorLabels.contains(text)) continue;
      if (text.isNotEmpty && !text.contains('/') && !text.contains('@')) {
        return text;
      }
    }
    return null;
  }

  static const _authorLabels = {'লেখা', 'লেখক', 'প্রতিবেদক', 'Author', 'By'};

  String _firstText(XmlElement parent, List<String> locals) {
    for (final l in locals) {
      final t = _text(parent, l);
      if (t.isNotEmpty) return t;
    }
    return '';
  }

  // ── Identity ──────────────────────────────────────────────────────────────

  /// Removes tracking params so the same story from RSS vs. share links dedupes.
  static String canonicalUrl(String link) {
    final trimmed = link.trim();
    try {
      final uri = Uri.parse(trimmed);
      if (uri.queryParameters.isEmpty) return trimmed;
      final kept = Map.of(uri.queryParameters)
        ..removeWhere(
          (k, _) =>
              k.startsWith('utm_') || k.startsWith('at_') || k == 'fbclid',
        );
      if (kept.length == uri.queryParameters.length) return trimmed;
      // Note: replace(queryParameters: null) would keep the old query.
      final base = trimmed.substring(0, trimmed.indexOf('?'));
      return kept.isEmpty
          ? base
          : Uri.parse(base).replace(queryParameters: kept).toString();
    } catch (_) {
      return trimmed;
    }
  }

  /// Stable id: two 32-bit FNV-1a hashes (safe on every platform's int size).
  static String articleIdFor(String url) {
    int fnv(String s, int seed) {
      var h = seed;
      for (final c in s.codeUnits) {
        h ^= c;
        h = (h * 0x01000193) & 0xFFFFFFFF;
      }
      return h;
    }

    final a = fnv(url, 0x811C9DC5).toRadixString(16).padLeft(8, '0');
    final b = fnv(
      url.split('').reversed.join(),
      0x01234567,
    ).toRadixString(16).padLeft(8, '0');
    return '$a$b';
  }
}
