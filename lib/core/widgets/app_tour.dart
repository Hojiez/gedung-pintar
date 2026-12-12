import 'package:material_ui/material_ui.dart';

import '../constants/app_strings.dart';

/// One stop of a guided tour: the widget to spotlight and what to say.
class TourStep {
  const TourStep({
    required this.target,
    required this.title,
    required this.body,
  });

  final GlobalKey target;
  final String title;
  final String body;
}

/// A short guided tour: dims the page, spotlights one widget per step and
/// explains it, with Lewati (skip), Kembali and Lanjut buttons.
///
/// Steps whose target is not on screen (for example a card that is hidden
/// for this user) are left out. Completes when the tour ends or is skipped.
abstract final class AppTour {
  /// Wraps the main menu (sidebar or bottom bar) so a tour can point at it.
  static final navigationKey = GlobalKey(debugLabel: 'tour-navigation');

  static Future<void> show(BuildContext context, List<TourStep> steps) async {
    final shown = [
      for (final s in steps)
        if (s.target.currentContext != null) s,
    ];
    if (shown.isEmpty) return;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      barrierLabel: AppStrings.tourSkip,
      pageBuilder: (context, _, _) => _TourOverlay(steps: shown),
    );
  }
}

class _TourOverlay extends StatefulWidget {
  const _TourOverlay({required this.steps});

  final List<TourStep> steps;

  @override
  State<_TourOverlay> createState() => _TourOverlayState();
}

class _TourOverlayState extends State<_TourOverlay> {
  int _index = 0;
  Rect? _hole;

  @override
  void initState() {
    super.initState();
    _focus();
  }

  /// Scrolls the current target into view, then measures it.
  Future<void> _focus() async {
    final target = widget.steps[_index].target.currentContext;
    if (target != null && target.mounted) {
      await Scrollable.ensureVisible(
        target,
        alignment: 0.3,
        duration: const Duration(milliseconds: 250),
      );
    }
    if (!mounted) return;
    final box = widget.steps[_index].target.currentContext?.findRenderObject();
    setState(() {
      _hole = box is RenderBox && box.hasSize
          ? (box.localToGlobal(Offset.zero) & box.size).inflate(6)
          : null;
    });
  }

  void _go(int index) {
    if (index >= widget.steps.length) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _index = index;
      _hole = null;
    });
    _focus();
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_index];
    final size = MediaQuery.sizeOf(context);
    final hole = _hole;
    final last = _index == widget.steps.length - 1;
    // Put the card under the spotlight when there is room, otherwise above it.
    final cardWidth = (size.width - 32).clamp(0.0, 360.0);
    // Under the spotlight if there is room, else above it, else (a tall
    // target such as the sidebar) beside it.
    const room = 220.0;
    final below = hole == null || hole.bottom + room < size.height;
    final above = !below && hole.top > room;
    final beside = !below && !above;
    final double left;
    if (hole == null) {
      left = (size.width - cardWidth) / 2;
    } else if (beside && hole.right + 12 + cardWidth < size.width) {
      left = hole.right + 12;
    } else if (beside && hole.left - 12 - cardWidth > 0) {
      left = hole.left - 12 - cardWidth;
    } else {
      left = hole.left.clamp(16.0, size.width - cardWidth - 16);
    }
    final double? top = below
        ? (hole?.bottom ?? size.height / 3) + 12
        : beside
        ? (hole.center.dy - room / 2).clamp(16.0, size.height - room)
        : null;

    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _SpotlightPainter(
              hole,
              Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        Positioned(
          left: left,
          width: cardWidth,
          top: top,
          bottom: above ? size.height - hole.top + 12 : null,
          child: Card(
            elevation: 8,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            step.title,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      Text(
                        '${_index + 1}/${widget.steps.length}',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(step.body),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(AppStrings.tourSkip),
                      ),
                      Expanded(
                        // Wraps onto a second line on narrow cards or big text.
                        child: OverflowBar(
                          alignment: MainAxisAlignment.end,
                          overflowAlignment: OverflowBarAlignment.end,
                          children: [
                            if (_index > 0)
                              TextButton(
                                onPressed: () => _go(_index - 1),
                                child: const Text(AppStrings.tourBack),
                              ),
                            FilledButton(
                              autofocus: true,
                              onPressed: () => _go(_index + 1),
                              child: Text(
                                last
                                    ? AppStrings.tourDone
                                    : AppStrings.tourNext,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Dims everything except a rounded hole around the target.
class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter(this.hole, this.ring);

  final Rect? hole;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final screen = Path()..addRect(Offset.zero & size);
    final h = hole;
    if (h == null) {
      canvas.drawPath(screen, Paint()..color = Colors.black54);
      return;
    }
    final rrect = RRect.fromRectAndRadius(h, const Radius.circular(16));
    canvas.drawPath(
      Path.combine(PathOperation.difference, screen, Path()..addRRect(rrect)),
      Paint()..color = Colors.black54,
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      old.hole != hole || old.ring != ring;
}
