/// Lenient date parser for the many formats Bangladeshi RSS feeds emit:
///
/// * RFC 822/1123: `Thu, 26 Nov 2026 06:01:26 GMT`, `... +0600`, `... +06:00`
/// * no timezone:  `Thu, 26 Nov 2026 11:41:19`  (assumed Asia/Dhaka)
/// * 2-digit year: `Fri, 22 Jul 22 18:00:00 +0600`
/// * long form:    `Thursday, 26 November 2026, 12:02:00 +0600`
/// * ISO 8601:     `2026-11-26T12:02:43+06:00`
///
/// Returns UTC, or null when unparseable. Pure and isolate-safe.
abstract final class FeedDateParser {
  /// Feeds without a zone are Bangladeshi local time (UTC+6).
  static const Duration defaultOffset = Duration(hours: 6);

  static const _months = {
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6, //
    'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  };

  static const _zones = {
    'gmt': 0, 'utc': 0, 'ut': 0, 'z': 0, 'bst': 6 * 60, //
    'est': -5 * 60, 'edt': -4 * 60, 'cst': -6 * 60, 'cdt': -5 * 60,
    'mst': -7 * 60, 'mdt': -6 * 60, 'pst': -8 * 60, 'pdt': -7 * 60,
    'ist': 5 * 60 + 30,
  };

  static final _rfc = RegExp(
    r'(\d{1,2})\s+([A-Za-z]{3,9})\.?\s+(\d{2,4}),?\s+(\d{1,2}):(\d{2})(?::(\d{2}))?\s*([+-]\d{2}:?\d{2}|[A-Za-z]{1,4})?',
  );

  static DateTime? parse(String? raw, {DateTime? now}) {
    if (raw == null) return null;
    final s = raw.trim();
    if (s.isEmpty) return null;

    final parsed = _tryIso(s) ?? _tryRfc(s);
    if (parsed == null) return null;

    // Guard against feeds with wrong zones putting items in the future.
    final ref = (now ?? DateTime.now()).toUtc();
    return parsed.isAfter(ref.add(const Duration(minutes: 5))) ? ref : parsed;
  }

  static DateTime? _tryIso(String s) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(s)) return null;
    final dt = DateTime.tryParse(s);
    if (dt == null) return null;
    // ISO without zone → treat as Dhaka local.
    final hasZone = RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(s);
    if (hasZone) return dt.toUtc();
    return DateTime.utc(
      dt.year,
      dt.month,
      dt.day,
      dt.hour,
      dt.minute,
      dt.second,
    ).subtract(defaultOffset);
  }

  static DateTime? _tryRfc(String s) {
    final m = _rfc.firstMatch(s);
    if (m == null) return null;
    final day = int.parse(m.group(1)!);
    final month = _months[m.group(2)!.substring(0, 3).toLowerCase()];
    if (month == null) return null;
    var year = int.parse(m.group(3)!);
    if (year < 100) year += 2000;
    final hour = int.parse(m.group(4)!);
    final minute = int.parse(m.group(5)!);
    final second = int.tryParse(m.group(6) ?? '') ?? 0;
    if (day > 31 || hour > 23 || minute > 59) return null;

    final offsetMinutes = _offsetMinutes(m.group(7));
    return DateTime.utc(
      year,
      month,
      day,
      hour,
      minute,
      second,
    ).subtract(Duration(minutes: offsetMinutes));
  }

  static int _offsetMinutes(String? zone) {
    if (zone == null || zone.isEmpty) return defaultOffset.inMinutes;
    final numeric = RegExp(r'^([+-])(\d{2}):?(\d{2})$').firstMatch(zone);
    if (numeric != null) {
      final sign = numeric.group(1) == '-' ? -1 : 1;
      return sign *
          (int.parse(numeric.group(2)!) * 60 + int.parse(numeric.group(3)!));
    }
    return _zones[zone.toLowerCase()] ?? defaultOffset.inMinutes;
  }
}
