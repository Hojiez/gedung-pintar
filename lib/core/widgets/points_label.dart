import 'package:material_ui/material_ui.dart';

import '../constants/app_strings.dart';
import '../format/formatters.dart';

/// "★ 150 poin" in the accent color. Used wherever points are shown.
class PointsLabel extends StatelessWidget {
  const PointsLabel({
    super.key,
    required this.points,
    this.style,
    this.color,
    this.showUnit = true,
    this.prefix = '',
  });

  final int points;
  final TextStyle? style;
  final Color? color;
  final bool showUnit;

  /// Put before the number, e.g. '+' for points to be earned.
  final String prefix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveColor = color ?? theme.colorScheme.secondary;
    final textStyle = (style ?? theme.textTheme.titleMedium)?.copyWith(
      color: effectiveColor,
      fontWeight: FontWeight.w700,
    );
    final text = '$prefix${Formatters.points(points)}';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.stars,
          color: effectiveColor,
          size: (textStyle?.fontSize ?? 16) * 1.1,
        ),
        const SizedBox(width: 4),
        Text(
          showUnit ? '$text ${AppStrings.pointsUnit}' : text,
          style: textStyle,
        ),
      ],
    );
  }
}
