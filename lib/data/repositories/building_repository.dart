import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/building.dart';

abstract interface class BuildingRepository {
  /// The building the [requester] belongs to.
  Future<Result<Building>> getMyBuilding(AppUser requester);
}
