import 'package:material_ui/material_ui.dart';

import '../layout/breakpoints.dart';

/// Common frame for every page inside the menu shell.
///
/// On wide screens it shows a large page title (there is no app bar).
/// On narrow screens the shell's app bar already shows the title.
/// Content is limited to [maxWidth] so it stays readable on big monitors.
class PageScaffold extends StatelessWidget {
  const PageScaffold({
    super.key,
    required this.title,
    required this.child,
    this.maxWidth = 960,
  });

  final String title;
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final wide = isWideLayout(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            wide ? 40 : 16,
            wide ? 40 : 8,
            wide ? 40 : 16,
            16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide) ...[
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 24),
              ],
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
