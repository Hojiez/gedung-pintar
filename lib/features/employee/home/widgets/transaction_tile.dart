import 'package:material_ui/material_ui.dart';

import '../../../../core/format/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../models/loyalty_transaction.dart';

/// One row of points history: reason, date and signed amount.
class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.transaction});

  final LoyaltyTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final earned = transaction.amount >= 0;
    final scheme = Theme.of(context).colorScheme;
    final palette = context.palette;
    // Points earned in green, points spent in amber.
    final color = earned ? scheme.primary : palette.accentText;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: earned ? scheme.primary : palette.accent,
        foregroundColor: earned ? scheme.onPrimary : palette.onAccent,
        child: Icon(earned ? Icons.add : Icons.remove, size: 20),
      ),
      title: Text(transaction.reason),
      subtitle: Text(Formatters.dateTime(transaction.createdAt)),
      trailing: Text(
        Formatters.signedPoints(transaction.amount),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    );
  }
}
