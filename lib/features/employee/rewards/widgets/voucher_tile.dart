import 'package:material_ui/material_ui.dart';

import '../../../../core/format/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../models/reward_redemption.dart';

/// One voucher the user owns, with its code.
class VoucherTile extends StatelessWidget {
  const VoucherTile({super.key, required this.voucher, this.onTap});

  final RewardRedemption voucher;

  /// Opens the voucher in full.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: const CircleAvatar(
        backgroundColor: AppColors.terra,
        foregroundColor: Colors.white,
        child: Icon(Icons.confirmation_number_outlined),
      ),
      title: Text(
        voucher.rewardName,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${Formatters.dateTime(voucher.createdAt)} · '
        '${Formatters.signedPoints(-voucher.costPoints)} poin',
      ),
      trailing: SelectableText(
        voucher.voucherCode,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: AppColors.azul,
        ),
      ),
    );
  }
}
