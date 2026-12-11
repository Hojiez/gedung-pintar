import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/format/formatters.dart';

/// The big "Absen Masuk" button. Turns into a confirmation once checked in.
/// Phase 1 placeholder: no face or location check yet.
class CheckInCard extends StatelessWidget {
  const CheckInCard({
    super.key,
    required this.checkedInAt,
    required this.isBusy,
    required this.onCheckIn,
    this.onResetDemo,
    this.disabledReason,
  });

  final DateTime? checkedInAt;
  final bool isBusy;
  final VoidCallback onCheckIn;
  final VoidCallback? onResetDemo;

  /// When set, check-in is unavailable here (for example on the website).
  final String? disabledReason;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final checkedInAt = this.checkedInAt;
    final done = checkedInAt != null;
    // Text on the card: readable on primary, or on tertiary once checked in.
    final fg = done ? scheme.onTertiary : scheme.onPrimary;

    return Card(
      color: done ? scheme.tertiary : scheme.primary,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: done || isBusy || disabledReason != null ? null : onCheckIn,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: fg.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: isBusy
                        ? Padding(
                            padding: const EdgeInsets.all(16),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: fg,
                            ),
                          )
                        : Icon(
                            done ? Icons.check : Icons.fingerprint,
                            color: fg,
                            size: 30,
                          ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          done
                              ? AppStrings.checkedInTitle
                              : AppStrings.checkInTitle,
                          style: textTheme.titleLarge?.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          done
                              ? '${AppStrings.checkedInAt} ${Formatters.time(checkedInAt)}'
                              : AppStrings.checkInNotYet,
                          style: TextStyle(color: fg.withValues(alpha: 0.9)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          disabledReason ?? AppStrings.checkInNote,
                          style: textTheme.bodySmall?.copyWith(
                            color: fg.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (done && onResetDemo != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: isBusy ? null : onResetDemo,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: fg,
                      side: BorderSide(color: fg.withValues(alpha: 0.5)),
                    ),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text(AppStrings.resetAttendanceDemo),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
