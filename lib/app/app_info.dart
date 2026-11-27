import 'package:package_info_plus/package_info_plus.dart';

/// Single source of truth for branding. The version is read from the
/// installed package so it can never drift from pubspec.yaml.
abstract final class AppInfo {
  static const String name = 'NewsFlutt';
  static const String fullName = 'NewsFlutt(Bangla)';
  static const String tagline = 'বাংলা খবর, এক জায়গায়';

  // Contact details shown in-app (Play News policy) and on the website.
  static const String developer = 'Fluttbiz IT Solutions';
  static const String contactEmail = 'fluttbizitsolutions@gmail.com';
  static const String website = 'https://buffercall.xyz/newsflutt-bangla/';
  static const String contactUrl = '${website}contact/';
  static const String privacyUrl = '${website}privacy-policy/';

  static String version = '';

  static Future<void> load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      version = info.version;
    } catch (_) {
      version = '';
    }
  }
}
