import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/service_item.dart';

abstract interface class ServiceRepository {
  /// Services offered in the requester's building.
  Future<Result<List<ServiceItem>>> listServicesInMyBuilding(AppUser requester);

  /// Building admin: add a new product/service to the building catalog.
  Future<Result<ServiceItem>> createService(
    AppUser requester, {
    required String name,
    required int priceRupiah,
    required ServiceCategory category,
  });

  /// Building admin: change a product's name, price and category. Orders
  /// already placed keep the name and price they were bought at.
  Future<Result<ServiceItem>> updateService(
    AppUser requester, {
    required String id,
    required String name,
    required int priceRupiah,
    required ServiceCategory category,
  });
}
