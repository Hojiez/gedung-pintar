import 'location_service.dart';

class StubLocationService implements LocationService {
  @override
  Future<GeoPosition?> getCurrentPosition() async => null;
}

LocationService createLocationService() => StubLocationService();
