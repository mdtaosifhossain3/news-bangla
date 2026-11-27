import 'news_category.dart';

/// A single news story. Immutable value-like entity identified by [id]
/// (derived from the canonical URL so the same story is deduplicated).
class Article {
  const Article({
    required this.id,
    required this.title,
    required this.url,
    required this.sourceId,
    required this.sourceName,
    required this.category,
    this.summary = '',
    this.contentHtml,
    this.imageUrl,
    this.publishedAt,
    this.author,
    this.tags = const [],
  });

  final String id;
  final String title;
  final String url;
  final String sourceId;
  final String sourceName;
  final NewsCategory category;

  /// Plain-text summary (HTML already stripped).
  final String summary;

  /// Rich HTML body when the feed provides one.
  final String? contentHtml;
  final String? imageUrl;
  final DateTime? publishedAt;
  final String? author;
  final List<String> tags;

  bool get hasImage => imageUrl != null && imageUrl!.isNotEmpty;

  Article copyWith({String? imageUrl}) => Article(
    id: id,
    title: title,
    url: url,
    sourceId: sourceId,
    sourceName: sourceName,
    category: category,
    summary: summary,
    contentHtml: contentHtml,
    imageUrl: imageUrl ?? this.imageUrl,
    publishedAt: publishedAt,
    author: author,
    tags: tags,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'url': url,
    'sourceId': sourceId,
    'sourceName': sourceName,
    'category': category.name,
    'summary': summary,
    'contentHtml': contentHtml,
    'imageUrl': imageUrl,
    'publishedAt': publishedAt?.toUtc().toIso8601String(),
    'author': author,
    'tags': tags,
  };

  static Article? tryFromJson(Map<String, Object?> json) {
    final id = json['id'];
    final title = json['title'];
    final url = json['url'];
    if (id is! String || title is! String || url is! String) return null;
    return Article(
      id: id,
      title: title,
      url: url,
      sourceId: json['sourceId'] as String? ?? '',
      sourceName: json['sourceName'] as String? ?? '',
      category: NewsCategory.fromName(json['category'] as String?),
      summary: json['summary'] as String? ?? '',
      contentHtml: json['contentHtml'] as String?,
      imageUrl: json['imageUrl'] as String?,
      publishedAt: DateTime.tryParse(json['publishedAt'] as String? ?? ''),
      author: json['author'] as String?,
      tags: (json['tags'] as List?)?.whereType<String>().toList() ?? const [],
    );
  }

  @override
  bool operator ==(Object other) => other is Article && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
