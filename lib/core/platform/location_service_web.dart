import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'location_service.dart';

class WebLocationService implements LocationService {
  @override
  Future<GeoPosition?> getCurrentPosition() {
    final completer = Completer<GeoPosition?>();
    
    // Check if geolocation is supported by checking if the geolocation property exists
    try {
      final nav = web.window.navigator;
      // Try to access geolocation - if it doesn't exist, it will throw
      final geo = nav.geolocation;
      
      geo.getCurrentPosition(
        ((web.GeolocationPosition pos) {
          if (!completer.isCompleted) {
            completer.complete(
              GeoPosition(
                latitude: pos.coords.latitude.toDouble(),
                longitude: pos.coords.longitude.toDouble(),
              ),
            );
          }
        }).toJS,
        ((web.GeolocationPositionError error) {
          // Error codes: 1 = PERMISSION_DENIED, 2 = POSITION_UNAVAILABLE, 3 = TIMEOUT
          if (!completer.isCompleted) {
            // Return null for all errors (including permission denied)
            completer.complete(null);
          }
        }).toJS,
        web.PositionOptions(
          enableHighAccuracy: true,
          timeout: 10000,
          maximumAge: 0, // Always get fresh position
        ),
      );
    } catch (e) {
      // Geolocation not supported or other error
      completer.complete(null);
    }
    
    return completer.future;
  }
}

LocationService createLocationService() => WebLocationService();
