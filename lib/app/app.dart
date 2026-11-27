import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app_info.dart';

import '../presentation/controllers/preferences_controller.dart';
import '../presentation/pages/onboarding/onboarding_page.dart';
import '../presentation/pages/shell/shell_page.dart';
import '../presentation/theme/app_theme.dart';

class NewsFluttApp extends StatelessWidget {
  const NewsFluttApp({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = Get.find<PreferencesController>();
    return GetMaterialApp(
      title: AppInfo.fullName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: prefs.themeMode.value,
      defaultTransition: Transition.cupertino,
      // Cap system font scaling so Bangla headlines never overflow cards.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(
              minScaleFactor: 0.9,
              maxScaleFactor: 1.25,
            ),
          ),
          child: child!,
        );
      },
      home: prefs.onboardingDone ? const ShellPage() : const OnboardingPage(),
    );
  }
}
