import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../theme/theme_controller.dart';

/// Switches between light and dark. [color] is for use on the dark sidebar.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final controller = context.read<ThemeController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: isDark ? 'Mode terang' : 'Mode gelap',
      color: color,
      icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
      onPressed: () =>
          controller.setMode(isDark ? ThemeMode.light : ThemeMode.dark),
    );
  }
}
