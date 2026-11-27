/// Bangla relative time and numerals ("৫ মিনিট আগে").
abstract final class BanglaFormat {
  static const _digits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  static const _months = [
    'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', //
    'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
  ];

  static String number(int n) => n.toString().split('').map((c) {
    final d = int.tryParse(c);
    return d == null ? c : _digits[d];
  }).join();

  static String timeAgo(DateTime? utc, {DateTime? now}) {
    if (utc == null) return '';
    final diff = (now ?? DateTime.now()).toUtc().difference(utc);
    if (diff.inMinutes < 1) return 'এইমাত্র';
    if (diff.inMinutes < 60) return '${number(diff.inMinutes)} মিনিট আগে';
    if (diff.inHours < 24) return '${number(diff.inHours)} ঘণ্টা আগে';
    if (diff.inDays < 7) return '${number(diff.inDays)} দিন আগে';
    return fullDate(utc);
  }

  /// "২৬ নভেম্বর ২০২৬, ১২:০২" in Dhaka time.
  static String fullDate(DateTime utc, {bool withTime = false}) {
    final d = utc.toUtc().add(const Duration(hours: 6));
    final date = '${number(d.day)} ${_months[d.month - 1]} ${number(d.year)}';
    if (!withTime) return date;
    final hh = number(d.hour).padLeft(2, '০');
    final mm = number(d.minute).padLeft(2, '০');
    return '$date, $hh:$mm';
  }

  /// Rough reading time at ~180 words/min.
  static String readingTime(String text) {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    final mins = (words / 180).ceil().clamp(1, 60);
    return '${number(mins)} মিনিটে পড়ুন';
  }
}
