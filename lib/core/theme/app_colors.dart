import 'package:material_ui/material_ui.dart';

/// The Gedung Pintar palette. Contrast was checked against WCAG:
/// white text on [azul], [terra] and [verde] passes 4.5:1.
abstract final class AppColors {
  /// Primary: sidebar, buttons, headings.
  static const azul = Color(0xFF28374A);

  /// Accent: points, highlights, the active menu item.
  static const terra = Color(0xFF754437);

  /// Secondary: category badges, "done" status. Use with white text only.
  static const verde = Color(0xFF6B6751);

  /// Cards, borders, text on dark backgrounds. Never use for text on light.
  static const areia = Color(0xFFD3C7AD);

  /// Page background: a lighter sand, easier to read than [areia].
  static const paper = Color(0xFFF7F3EA);

  /// Card background.
  static const card = Color(0xFFFFFDF8);

  /// Main text color.
  static const ink = Color(0xFF1E2633);

  /// A clear red for errors, so they are not confused with [terra].
  static const error = Color(0xFFB3261E);
}
