import 'package:flutter/material.dart';

/// Design tokens (Domoco-inspired: calm greys, ink-black type, green accent).
/// Exposed as a ThemeExtension so every widget reads colors from the theme
/// and dark mode needs no per-widget branching.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.canvas,
    required this.card,
    required this.muted,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
    required this.divider,
    required this.accent,
    required this.onAccent,
    required this.link,
    required this.pill,
    required this.onPill,
    required this.danger,
    required this.shadow,
  });

  /// Page background.
  final Color canvas;

  /// Card / sheet surface.
  final Color card;

  /// Search fields, image placeholders, chips.
  final Color muted;

  /// Primary text.
  final Color ink;

  /// Secondary text (meta, captions).
  final Color inkSoft;

  /// Tertiary text, inactive icons.
  final Color inkFaint;
  final Color divider;

  /// Brand green (primary actions, "+" follow, onboarding CTA).
  final Color accent;
  final Color onAccent;

  /// "Follow" / "See all" text actions.
  final Color link;

  /// Active nav pill, primary dark buttons.
  final Color pill;
  final Color onPill;
  final Color danger;
  final Color shadow;

  static const light = AppPalette(
    canvas: Color(0xFFF6F6F7),
    card: Color(0xFFFFFFFF),
    muted: Color(0xFFEFEFF1),
    ink: Color(0xFF111114),
    inkSoft: Color(0xFF6B6B73),
    inkFaint: Color(0xFFA3A3AB),
    divider: Color(0xFFE7E7EA),
    accent: Color(0xFF5DB664),
    onAccent: Color(0xFFFFFFFF),
    link: Color(0xFF2F80ED),
    pill: Color(0xFF111114),
    onPill: Color(0xFFFFFFFF),
    danger: Color(0xFFE5484D),
    shadow: Color(0x0F000000),
  );

  static const dark = AppPalette(
    canvas: Color(0xFF0C0C0E),
    card: Color(0xFF17171A),
    muted: Color(0xFF232327),
    ink: Color(0xFFF2F2F4),
    inkSoft: Color(0xFFA0A0A8),
    inkFaint: Color(0xFF6C6C74),
    divider: Color(0xFF2A2A2F),
    accent: Color(0xFF6FCF7C),
    onAccent: Color(0xFF0C0C0E),
    link: Color(0xFF5EA2FF),
    pill: Color(0xFFF2F2F4),
    onPill: Color(0xFF111114),
    danger: Color(0xFFFF6B6B),
    shadow: Color(0x00000000),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      canvas: l(canvas, other.canvas),
      card: l(card, other.card),
      muted: l(muted, other.muted),
      ink: l(ink, other.ink),
      inkSoft: l(inkSoft, other.inkSoft),
      inkFaint: l(inkFaint, other.inkFaint),
      divider: l(divider, other.divider),
      accent: l(accent, other.accent),
      onAccent: l(onAccent, other.onAccent),
      link: l(link, other.link),
      pill: l(pill, other.pill),
      onPill: l(onPill, other.onPill),
      danger: l(danger, other.danger),
      shadow: l(shadow, other.shadow),
    );
  }
}

extension AppPaletteX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
  TextTheme get text => Theme.of(this).textTheme;
}

/// Spacing scale (4-pt grid) and radii.
abstract final class Gap {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 20, xxl = 24;
  static const double page = 20; // horizontal page gutter
}

abstract final class Radii {
  static const double sm = 10, md = 14, lg = 18, xl = 24, pill = 100;
}
