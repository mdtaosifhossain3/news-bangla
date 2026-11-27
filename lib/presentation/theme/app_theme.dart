import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_palette.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(AppPalette.light, Brightness.light);
  static ThemeData dark() => _build(AppPalette.dark, Brightness.dark);

  static const _font = 'Poppins';

  static ThemeData _build(AppPalette p, Brightness b) {
    final scheme = ColorScheme.fromSeed(seedColor: p.accent, brightness: b)
        .copyWith(
          primary: p.ink,
          onPrimary: p.card,
          secondary: p.accent,
          onSecondary: p.onAccent,
          surface: p.card,
          onSurface: p.ink,
          error: p.danger,
          outline: p.divider,
          surfaceContainerHighest: p.muted,
        );

    // Bangla glyphs aren't in Poppins; Android falls back to Noto Sans Bengali.
    // Line heights are generous because Bangla conjuncts are tall.
    TextStyle s(double size, FontWeight w, {Color? c, double h = 1.4}) =>
        TextStyle(
          fontFamily: _font,
          fontSize: size,
          fontWeight: w,
          color: c ?? p.ink,
          height: h,
        );

    final text = TextTheme(
      displaySmall: s(30, FontWeight.w700, h: 1.2),
      headlineMedium: s(24, FontWeight.w700, h: 1.3),
      headlineSmall: s(20, FontWeight.w700, h: 1.35),
      titleLarge: s(18, FontWeight.w600, h: 1.4),
      titleMedium: s(16, FontWeight.w600, h: 1.45),
      titleSmall: s(14, FontWeight.w600, h: 1.45),
      bodyLarge: s(16, FontWeight.w400, h: 1.7),
      bodyMedium: s(14, FontWeight.w400, h: 1.55),
      bodySmall: s(12, FontWeight.w400, c: p.inkSoft, h: 1.45),
      labelLarge: s(14, FontWeight.w600, h: 1.2),
      labelMedium: s(12, FontWeight.w500, c: p.inkSoft, h: 1.2),
      labelSmall: s(11, FontWeight.w500, c: p.inkFaint, h: 1.2),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      fontFamily: _font,
      colorScheme: scheme,
      textTheme: text,
      scaffoldBackgroundColor: p.canvas,
      canvasColor: p.canvas,
      dividerColor: p.divider,
      splashFactory: InkSparkle.splashFactory,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: s(16, FontWeight.w600),
        systemOverlayStyle: b == Brightness.light
            ? SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
              )
            : SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
              ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.muted,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: s(14, FontWeight.w400, c: p.inkFaint, h: 1.2),
        prefixIconColor: p.inkFaint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.pill,
          foregroundColor: p.onPill,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
          ),
          textStyle: s(15, FontWeight.w600, h: 1.2),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.link,
          textStyle: s(13, FontWeight.w600, h: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(48, 40),
        ),
      ),
      // Pin sheets/dialogs to palette surfaces (M3 would tint them with the seed).
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: p.inkFaint,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.ink,
        textColor: p.ink,
        contentPadding: const EdgeInsets.symmetric(horizontal: Gap.page),
        minLeadingWidth: 24,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.ink,
        thumbColor: p.ink,
        inactiveTrackColor: p.muted,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected) ? p.onAccent : p.inkFaint,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected) ? p.accent : p.muted,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.ink),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
    );
  }
}
