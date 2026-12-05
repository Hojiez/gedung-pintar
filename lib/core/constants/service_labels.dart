import 'package:material_ui/material_ui.dart';

import '../../models/order.dart';
import '../../models/service_item.dart';

/// Indonesian label and icon of each service category.
extension ServiceCategoryLabel on ServiceCategory {
  String get label => switch (this) {
    ServiceCategory.galon => 'Galon',
    ServiceCategory.vending => 'Vending',
    ServiceCategory.market => 'Market',
    ServiceCategory.laundry => 'Laundry',
  };

  IconData get icon => switch (this) {
    ServiceCategory.galon => Icons.water_drop_outlined,
    ServiceCategory.vending => Icons.local_drink_outlined,
    ServiceCategory.market => Icons.shopping_basket_outlined,
    ServiceCategory.laundry => Icons.local_laundry_service_outlined,
  };
}

/// Indonesian label of each order status.
extension OrderStatusLabel on OrderStatus {
  String get label => switch (this) {
    OrderStatus.awaitingPayment => 'Belum dibayar',
    OrderStatus.pending => 'Menunggu',
    OrderStatus.done => 'Selesai',
    OrderStatus.cancelled => 'Dibatalkan',
  };
}
