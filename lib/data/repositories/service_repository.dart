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
}
