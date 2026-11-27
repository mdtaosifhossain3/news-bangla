import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../controllers/preferences_controller.dart';
import '../../theme/app_palette.dart';
import '../../widgets/app_logo.dart';
import '../shell/shell_page.dart';

/// Three dark intro slides (Domoco onboarding). The feed is already loading
/// in the background while the user reads these.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _pager = PageController();
  int _page = 0;

  static const _slides = [
    (
      Icons.newspaper_rounded,
      'পকেটে সব খবর',
      '১৪টি জনপ্রিয় সংবাদ মাধ্যমের খবর এক অ্যাপে, যেখান থেকে খুশি পড়ুন।',
    ),
    (
      Icons.auto_awesome_rounded,
      'সহজে বুঝুন',
      'বিভাগ অনুযায়ী সাজানো খবর, পছন্দের মাধ্যম ফলো করুন।',
    ),
    (
      Icons.headphones_rounded,
      'পড়ুন বা শুনুন',
      'খবর সংরক্ষণ করুন, অফলাইনে পড়ুন, অথবা পড়ে শোনানোর সুবিধা নিন।',
    ),
  ];

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await Get.find<PreferencesController>().completeOnboarding();
    Get.offAll<void>(() => const ShellPage(), transition: Transition.fadeIn);
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppPalette.dark.accent;
    // Light status-bar icons over the dark artwork.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            PageView.builder(
              controller: _pager,
              itemCount: _slides.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) => _Art(index: i, icon: _slides[i].$1),
            ),
            // Bottom scrim + copy
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.35, 0.75],
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.92),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppLogo(size: 44, inverted: true),
                    const Spacer(),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Column(
                        key: ValueKey(_page),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _slides[_page].$2,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              height: 1.3,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _slides[_page].$3,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 15,
                              height: 1.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        for (var i = 0; i < _slides.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(right: 6),
                            width: i == _page ? 20 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: i == _page ? Colors.white : Colors.white24,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        FilledButton(
                          onPressed: () {
                            if (_page < _slides.length - 1) {
                              _pager.nextPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutCubic,
                              );
                            } else {
                              _finish();
                            }
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(150, 50),
                          ),
                          child: Text(
                            _page < _slides.length - 1
                                ? 'পরবর্তী'
                                : 'শুরু করুন',
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: _finish,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white70,
                          ),
                          child: const Text('এড়িয়ে যান'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Abstract monochrome artwork (no bundled photos needed).
class _Art extends StatelessWidget {
  const _Art({required this.index, required this.icon});
  final int index;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    const palettes = [
      [Color(0xFF2B2B2E), Color(0xFF0B0B0C)],
      [Color(0xFF1E2A22), Color(0xFF0A0C0B)],
      [Color(0xFF26232E), Color(0xFF0B0A0C)],
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0.3, -0.5),
          radius: 1.1,
          colors: palettes[index],
        ),
      ),
      child: Align(
        alignment: const Alignment(0, -0.45),
        child: LayoutBuilder(
          builder: (context, c) {
            final size = c.maxWidth * 0.55;
            return Stack(
              alignment: Alignment.center,
              children: [
                for (var r = 3; r >= 1; r--)
                  Container(
                    width: size * (0.6 + r * 0.25),
                    height: size * (0.6 + r * 0.25),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.04 * r),
                      ),
                    ),
                  ),
                Icon(
                  icon,
                  size: size * 0.45,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
