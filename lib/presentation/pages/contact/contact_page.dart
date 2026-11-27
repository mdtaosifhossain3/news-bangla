import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_info.dart';
import '../../../core/utils/app_logger.dart';
import '../../theme/app_palette.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/app_toast.dart';

/// "Contact us" page required by Google Play's News & Magazines policy:
/// developer email, website and privacy policy, all tappable.
class ContactPage extends StatelessWidget {
  const ContactPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('যোগাযোগ করুন (Contact us)')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          Gap.page,
          Gap.md,
          Gap.page,
          MediaQuery.paddingOf(context).bottom + Gap.xxl,
        ),
        children: [
          Row(
            children: [
              const AppLogo(size: 52),
              const SizedBox(width: Gap.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppInfo.fullName, style: context.text.titleLarge),
                    Text(
                      'ডেভেলপার: ${AppInfo.developer}',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.lg),
          Text(
            'প্রশ্ন, মতামত, ভুল সংশোধন বা কোনো খবর নিয়ে অভিযোগ থাকলে আমাদের ইমেইল করুন।',
            style: context.text.bodyMedium,
          ),
          const SizedBox(height: Gap.lg),
          _Card(
            children: [
              _ContactTile(
                icon: Icons.email_outlined,
                label: 'ইমেইল (Email)',
                value: AppInfo.contactEmail,
                onTap: _email,
                onLongPress: () => _copy(AppInfo.contactEmail),
              ),
              _ContactTile(
                icon: Icons.language_rounded,
                label: 'ওয়েবসাইট (Website)',
                value: AppInfo.website,
                onTap: () => _open(AppInfo.website),
              ),
              _ContactTile(
                icon: Icons.contact_page_outlined,
                label: 'যোগাযোগ পাতা (Contact page)',
                value: AppInfo.contactUrl,
                onTap: () => _open(AppInfo.contactUrl),
              ),
              _ContactTile(
                icon: Icons.privacy_tip_outlined,
                label: 'গোপনীয়তা নীতি (Privacy policy)',
                value: AppInfo.privacyUrl,
                onTap: () => _open(AppInfo.privacyUrl),
              ),
            ],
          ),
          const SizedBox(height: Gap.md),
          FilledButton.icon(
            onPressed: _email,
            icon: const Icon(Icons.send_rounded),
            label: const Text('ইমেইল পাঠান'),
          ),
          const SizedBox(height: Gap.xl),
          Text('খবরের উৎস', style: context.text.titleMedium),
          const SizedBox(height: Gap.sm),
          Text(
            '${AppInfo.fullName} একটি খবর সংগ্রাহক অ্যাপ। প্রতিটি খবরে মূল '
            'প্রকাশকের নাম, লেখকের নাম (প্রকাশক দিলে) ও প্রকাশের সময় দেখানো হয় '
            'এবং মূল খবরের লিংক দেওয়া থাকে। নির্দিষ্ট কোনো খবরের বিষয়বস্তু নিয়ে '
            'প্রশ্ন থাকলে সংশ্লিষ্ট প্রকাশকের সাথেও যোগাযোগ করুন।',
            style: context.text.bodySmall?.copyWith(color: p.inkSoft),
          ),
        ],
      ),
    );
  }

  static Future<void> _email() async {
    final uri = Uri(
      scheme: 'mailto',
      path: AppInfo.contactEmail,
      query: 'subject=${Uri.encodeComponent(AppInfo.fullName)}',
    );
    try {
      if (await launchUrl(uri)) return;
    } catch (e) {
      AppLogger.error('mailto failed', e);
    }
    await _copy(AppInfo.contactEmail);
  }

  static Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    AppToast.show('ইমেইল ঠিকানা কপি হয়েছে');
  }

  static Future<void> _open(String url) async {
    try {
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!ok) AppToast.error('ব্রাউজার খোলা যায়নি');
    } catch (e) {
      AppLogger.error('Launch failed', e);
      AppToast.error('ব্রাউজার খোলা যায়নি');
    }
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.palette.card,
      borderRadius: BorderRadius.circular(Radii.lg),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.onLongPress,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: Gap.lg),
      leading: Icon(icon, size: 22, color: p.ink),
      title: Text(label, style: context.text.labelMedium),
      subtitle: Text(
        value,
        style: context.text.bodyMedium?.copyWith(color: p.accent),
      ),
      trailing: Icon(Icons.open_in_new_rounded, size: 18, color: p.inkFaint),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}
