import 'article.dart';

/// An entry in the in-app notification center.
class NewsNotification {
  const NewsNotification({
    required this.article,
    required this.receivedAt,
    this.read = false,
  });

  final Article article;
  final DateTime receivedAt;
  final bool read;

  String get id => article.id;
}
