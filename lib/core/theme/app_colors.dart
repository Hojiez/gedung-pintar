import 'package:material_ui/material_ui.dart';

/// Palette "Hijau Sage": calm green with an amber accent, in a light and a
/// dark set. Contrast was checked against WCAG AA (4.5:1) for every text and
/// button pair.
///
/// The standard roles live in the [ColorScheme] (see app_theme.dart); the
/// roles a ColorScheme does not have live here and are read with
/// `context.palette`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.hero,
    required this.onHero,
    required this.accent,
    required this.onAccent,
    required this.accentText,
    required this.pill,
    required this.onPill,
    required this.warn,
    required this.warnBg,
  });

  /// Deep surfaces: sidebar, brand panel, points card, cart bar.
  final Color hero;
  final Color onHero;

  /// Amber for highlights and key actions (use [onAccent] on top of it).
  final Color accent;
  final Color onAccent;

  /// A darker amber that is readable as text on the page background.
  final Color accentText;

  /// Soft green for the selected menu item and small tonal chips.
  final Color pill;
  final Color onPill;

  /// "Waiting" state: unpaid orders, the payment countdown.
  final Color warn;
  final Color warnBg;

  static const light = AppPalette(
    hero: Color(0xFF24533D),
    onHero: Color(0xFFEEF6EF),
    accent: Color(0xFFD18A00),
    onAccent: Color(0xFF1F1400),
    accentText: Color(0xFF8A5A00),
    pill: Color(0xFFDDEBDD),
    onPill: Color(0xFF24533D),
    warn: Color(0xFF7A5200),
    warnBg: Color(0xFFFFF1CC),
  );

  static const dark = AppPalette(
    hero: Color(0xFF1E3D2E),
    onHero: Color(0xFFE6EEE8),
    accent: Color(0xFFF2B33D),
    onAccent: Color(0xFF2A1C00),
    accentText: Color(0xFFF2B33D),
    pill: Color(0xFF22392C),
    onPill: Color(0xFFA8DEC0),
    warn: Color(0xFFF2C86B),
    warnBg: Color(0xFF3A2E10),
  );

  @override
  AppPalette copyWith({
    Color? hero,
    Color? onHero,
    Color? accent,
    Color? onAccent,
    Color? accentText,
    Color? pill,
    Color? onPill,
    Color? warn,
    Color? warnBg,
  }) => AppPalette(
    hero: hero ?? this.hero,
    onHero: onHero ?? this.onHero,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    accentText: accentText ?? this.accentText,
    pill: pill ?? this.pill,
    onPill: onPill ?? this.onPill,
    warn: warn ?? this.warn,
    warnBg: warnBg ?? this.warnBg,
  );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      hero: Color.lerp(hero, other.hero, t)!,
      onHero: Color.lerp(onHero, other.onHero, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      pill: Color.lerp(pill, other.pill, t)!,
      onPill: Color.lerp(onPill, other.onPill, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
      warnBg: Color.lerp(warnBg, other.warnBg, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
