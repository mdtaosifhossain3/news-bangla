import '../../domain/entities/news_category.dart';
import '../../domain/entities/news_source.dart';
import '../../domain/repositories/source_repository.dart';

/// Static catalog of verified feeds (checked 2026-11-26: HTTP 200, fresh items).
///
/// Removed: Somoy News (404), NTV / Daily Star / TBS (stale for months),
/// DW Bangla (feed gone). Jugantor, Kaler Kantho, Bangladesh Pratidin,
/// Kalbela block non-browser clients (403), so they are not listed.
///
/// To add a portal, append a [NewsSource] here — nothing else changes (OCP).
class SourceCatalog implements SourceRepository {
  const SourceCatalog();

  static const List<NewsSource> sources = [
    // ── Tier 1: loaded first ──────────────────────────────────────────────
    NewsSource(
      id: 'prothomalo',
      name: 'Prothom Alo',
      nameBn: 'প্রথম আলো',
      feedUrl: 'https://www.prothomalo.com/feed/',
      homepage: 'https://www.prothomalo.com',
      brandColor: 0xFF1A73E8,
      initials: 'PA',
      description: 'দেশের সর্বাধিক পঠিত দৈনিক',
    ),
    NewsSource(
      id: 'ittefaq',
      name: 'Ittefaq',
      nameBn: 'ইত্তেফাক',
      feedUrl: 'https://www.ittefaq.com.bd/feed/',
      homepage: 'https://www.ittefaq.com.bd',
      brandColor: 0xFFC62828,
      initials: 'IT',
      description: 'প্রাচীনতম দৈনিকগুলোর একটি',
    ),
    NewsSource(
      id: 'jagonews',
      name: 'Jago News 24',
      nameBn: 'জাগো নিউজ',
      feedUrl: 'https://www.jagonews24.com/rss/rss.xml',
      homepage: 'https://www.jagonews24.com',
      brandColor: 0xFF0D47A1,
      initials: 'JN',
      description: 'অনলাইন নিউজ পোর্টাল',
    ),
    NewsSource(
      id: 'banglatribune',
      name: 'Bangla Tribune',
      nameBn: 'বাংলা ট্রিবিউন',
      feedUrl: 'https://www.banglatribune.com/feed/',
      homepage: 'https://www.banglatribune.com',
      brandColor: 0xFFD32F2F,
      initials: 'BT',
      description: 'সত্য প্রকাশে আপসহীন',
    ),
    NewsSource(
      id: 'dhakapost',
      name: 'Dhaka Post',
      nameBn: 'ঢাকা পোস্ট',
      feedUrl: 'https://www.dhakapost.com/rss/rss.xml',
      homepage: 'https://www.dhakapost.com',
      brandColor: 0xFF00897B,
      initials: 'DP',
      description: 'সর্বশেষ সংবাদ',
    ),
    NewsSource(
      id: 'bbcbangla',
      name: 'BBC Bangla',
      nameBn: 'বিবিসি বাংলা',
      feedUrl: 'https://feeds.bbci.co.uk/bengali/rss.xml',
      homepage: 'https://www.bbc.com/bengali',
      brandColor: 0xFFB80000,
      initials: 'BBC',
      description: 'আন্তর্জাতিক ও দেশের সংবাদ',
    ),
    // ── Tier 2 ───────────────────────────────────────────────────────────
    NewsSource(
      id: 'risingbd',
      name: 'RisingBD',
      nameBn: 'রাইজিংবিডি',
      feedUrl: 'https://www.risingbd.com/rss/rss.xml',
      homepage: 'https://www.risingbd.com',
      brandColor: 0xFFEF6C00,
      initials: 'RB',
      tier: 2,
      description: 'অনলাইন নিউজ পোর্টাল',
    ),
    NewsSource(
      id: 'banglanews24',
      name: 'Banglanews24',
      nameBn: 'বাংলানিউজ২৪',
      feedUrl: 'https://www.banglanews24.com/rss.xml',
      homepage: 'https://www.banglanews24.com',
      brandColor: 0xFF2E7D32,
      initials: 'BN',
      tier: 2,
      description: 'সারা বিশ্বের সংবাদ',
    ),
    NewsSource(
      id: 'channel24',
      name: 'Channel 24',
      nameBn: 'চ্যানেল ২৪',
      feedUrl: 'https://www.channel24bd.tv/rss/rss.xml',
      homepage: 'https://www.channel24bd.tv',
      brandColor: 0xFF6A1B9A,
      initials: 'C24',
      tier: 2,
      description: 'টেলিভিশন সংবাদ',
    ),
    NewsSource(
      id: 'bd24live',
      name: 'BD24Live',
      nameBn: 'বিডি২৪লাইভ',
      feedUrl: 'https://www.bd24live.com/bangla/feed',
      homepage: 'https://www.bd24live.com/bangla',
      brandColor: 0xFF1565C0,
      initials: 'B24',
      tier: 2,
      description: 'সর্বশেষ খবর',
    ),
    NewsSource(
      id: 'sarabangla',
      name: 'Sarabangla',
      nameBn: 'সারাবাংলা',
      feedUrl: 'https://sarabangla.net/feed/',
      homepage: 'https://sarabangla.net',
      brandColor: 0xFF00695C,
      initials: 'SB',
      tier: 2,
      description: 'দেশের খবর',
    ),
    // ── Tier 3 ───────────────────────────────────────────────────────────
    NewsSource(
      id: 'zoombangla',
      name: 'Zoom Bangla',
      nameBn: 'জুম বাংলা',
      feedUrl: 'https://zoombangla.com/feed/',
      homepage: 'https://zoombangla.com',
      brandColor: 0xFFAD1457,
      initials: 'ZB',
      tier: 3,
      description: 'অনলাইন নিউজ',
    ),
    NewsSource(
      id: 'techshohor',
      name: 'TechShohor',
      nameBn: 'টেকশহর',
      feedUrl: 'https://techshohor.com/feed/',
      homepage: 'https://techshohor.com',
      brandColor: 0xFF0277BD,
      initials: 'TS',
      tier: 3,
      defaultCategory: NewsCategory.technology,
      description: 'প্রযুক্তির খবর',
    ),
    NewsSource(
      id: 'prothomalo_en',
      name: 'Prothom Alo English',
      nameBn: 'প্রথম আলো ইংরেজি',
      feedUrl: 'https://en.prothomalo.com/feed/',
      homepage: 'https://en.prothomalo.com',
      brandColor: 0xFF37474F,
      initials: 'PE',
      language: 'en',
      tier: 3,
      description: 'English edition',
    ),
  ];

  static final Map<String, NewsSource> _byId = {
    for (final s in sources) s.id: s,
  };

  @override
  List<NewsSource> all() => sources;

  @override
  NewsSource? byId(String id) => _byId[id];
}
