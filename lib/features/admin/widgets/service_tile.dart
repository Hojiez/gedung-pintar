import 'package:material_ui/material_ui.dart';

import '../../../core/format/formatters.dart';
import '../../../core/loyalty/loyalty_rules.dart';
import '../../../core/widgets/category_badge.dart';
import '../../../core/widgets/points_label.dart';
import '../../../models/service_item.dart';

/// One service in the admin's list.
class ServiceTile extends StatelessWidget {
  const ServiceTile({super.key, required this.service});

  final ServiceItem service;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(
        service.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Align(
          alignment: Alignment.centerLeft,
          child: CategoryBadge(category: service.category),
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            Formatters.rupiah(service.priceRupiah),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          PointsLabel(
            points: LoyaltyRules.pointsForPurchase(service.priceRupiah),
            prefix: '+',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
