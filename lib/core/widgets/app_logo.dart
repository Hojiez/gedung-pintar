import 'package:material_ui/material_ui.dart';

import '../constants/app_strings.dart';
import '../theme/app_colors.dart';

/// The app logo: a building icon and the app name.
/// Set [onDark] when placed on the dark sidebar or brand panel.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.onDark = false, this.size = 36});

  final bool onDark;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scheme = Theme.of(context).colorScheme;
    // On the dark sidebar: light tile; elsewhere: the primary color.
    final tile = onDark ? palette.onHero : scheme.primary;
    final glyph = onDark ? palette.hero : scheme.onPrimary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: tile,
            borderRadius: BorderRadius.circular(size * 0.28),
          ),
          child: Icon(
            Icons.apartment,
            size: size * 0.6,
            color: glyph,
          ),
        ),
        SizedBox(width: size * 0.3),
        Flexible(
          child: Text(
            AppStrings.appName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: size * 0.5,
              fontWeight: FontWeight.w700,
              color: onDark ? palette.onHero : scheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}
