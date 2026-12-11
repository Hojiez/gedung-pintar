import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

const _lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF2F6B4F),
  onPrimary: Colors.white,
  primaryContainer: Color(0xFFDDEBDD),
  onPrimaryContainer: Color(0xFF24533D),
  secondary: Color(0xFFD18A00),
  onSecondary: Color(0xFF1F1400),
  secondaryContainer: Color(0xFFF6E6BF),
  onSecondaryContainer: Color(0xFF5C3D00),
  tertiary: Color(0xFF4F6F5C),
  onTertiary: Colors.white,
  tertiaryContainer: Color(0xFFE0EBE3),
  onTertiaryContainer: Color(0xFF243A2E),
  error: Color(0xFFB3261E),
  onError: Colors.white,
  errorContainer: Color(0xFFF9DEDC),
  onErrorContainer: Color(0xFF410E0B),
  surface: Color(0xFFF4F6F0),
  onSurface: Color(0xFF1B2A22),
  onSurfaceVariant: Color(0xFF56675C),
  surfaceContainerLowest: Color(0xFFFDFEFB),
  surfaceContainerLow: Color(0xFFF9FBF6),
  surfaceContainer: Color(0xFFEEF2E8),
  surfaceContainerHigh: Color(0xFFE3EADB),
  surfaceContainerHighest: Color(0xFFDAE2D2),
  outline: Color(0xFFB9C6B1),
  outlineVariant: Color(0xFFDAE2D2),
);

const _darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF7CCB9F),
  onPrimary: Color(0xFF08241A),
  primaryContainer: Color(0xFF22392C),
  onPrimaryContainer: Color(0xFFA8DEC0),
  secondary: Color(0xFFF2B33D),
  onSecondary: Color(0xFF2A1C00),
  secondaryContainer: Color(0xFF3A2E10),
  onSecondaryContainer: Color(0xFFF2C86B),
  tertiary: Color(0xFF9CC3AE),
  onTertiary: Color(0xFF0E2A1C),
  tertiaryContainer: Color(0xFF2A3F33),
  onTertiaryContainer: Color(0xFFD0E6D9),
  error: Color(0xFFF2B8B5),
  onError: Color(0xFF601410),
  errorContainer: Color(0xFF8C1D18),
  onErrorContainer: Color(0xFFF9DEDC),
  surface: Color(0xFF0E1511),
  onSurface: Color(0xFFE6EEE8),
  onSurfaceVariant: Color(0xFF93A89B),
  surfaceContainerLowest: Color(0xFF161F1A),
  surfaceContainerLow: Color(0xFF131B16),
  surfaceContainer: Color(0xFF1A241E),
  surfaceContainerHigh: Color(0xFF1F2B24),
  surfaceContainerHighest: Color(0xFF26352C),
  outline: Color(0xFF3A4C41),
  outlineVariant: Color(0xFF26352C),
);

/// Builds the app-wide theme (light or dark) from the "Hijau Sage" palette.
/// Widgets read colors from `Theme.of(context)` and `context.palette`
/// instead of hard-coding them.
ThemeData buildAppTheme({Brightness brightness = Brightness.light}) {
  final dark = brightness == Brightness.dark;
  final scheme = dark ? _darkScheme : _lightScheme;
  final palette = dark ? AppPalette.dark : AppPalette.light;

  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: 'PlusJakartaSans',
    scaffoldBackgroundColor: scheme.surface,
    extensions: [palette],
  );
  final rounded12 = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: base.textTheme.titleLarge?.copyWith(
        fontFamily: 'PlusJakartaSans',
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLowest,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: rounded12,
        textStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: rounded12,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outline),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      indicatorColor: scheme.primaryContainer,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? scheme.onPrimaryContainer
              : scheme.onSurfaceVariant,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.onPrimaryContainer
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? scheme.surfaceContainerHighest : scheme.onSurface,
      contentTextStyle: TextStyle(
        color: dark ? scheme.onSurface : scheme.surface,
        fontFamily: 'PlusJakartaSans',
      ),
    ),
  );
}
