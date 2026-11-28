import 'package:material_ui/material_ui.dart';

/// Screen-width thresholds, following Material 3 window size classes.
abstract final class Breakpoints {
  /// From this width the sidebar replaces the bottom bar.
  static const sidebar = 600.0;

  /// From this width the login screen shows the brand panel.
  static const splitLogin = 840.0;
}

/// True on tablets and desktops. Shell and pages use the same rule.
bool isWideLayout(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= Breakpoints.sidebar;
