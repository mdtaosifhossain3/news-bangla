import 'package:html/parser.dart' as html_parser;

/// Converts feed HTML snippets to clean plain text. Pure and isolate-safe.
abstract final class HtmlText {
  static final _ws = RegExp(r'\s+');
  static final _hasMarkup = RegExp(r'<[a-zA-Z/!]|&[a-zA-Z#0-9]+;');

  static String toPlain(String? input) {
    if (input == null) return '';
    final trimmed = input.trim();
    if (trimmed.isEmpty) return '';
    if (!_hasMarkup.hasMatch(trimmed)) return trimmed.replaceAll(_ws, ' ');
    try {
      final fragment = html_parser.parseFragment(trimmed);
      // Remove non-content nodes before reading text.
      for (final tag in const [
        'script',
        'style',
        'iframe',
        'figure',
        'noscript',
      ]) {
        for (final el in fragment.querySelectorAll(tag)) {
          el.remove();
        }
      }
      return (fragment.text ?? '').replaceAll(_ws, ' ').trim();
    } catch (_) {
      return trimmed
          .replaceAll(RegExp(r'<[^>]*>'), ' ')
          .replaceAll(_ws, ' ')
          .trim();
    }
  }

  /// Truncates on a word boundary.
  static String excerpt(String text, {int maxChars = 220}) {
    if (text.length <= maxChars) return text;
    final cut = text.lastIndexOf(' ', maxChars);
    return '${text.substring(0, cut > maxChars ~/ 2 ? cut : maxChars).trim()}…';
  }
}
