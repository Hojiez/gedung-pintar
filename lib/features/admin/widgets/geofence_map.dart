import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// OpenStreetMap preview of the attendance geofence: tap to move the centre,
/// the circle follows the radius field. Reads and writes the same text
/// controllers as the form fields, so typing and tapping stay in sync.
class GeofenceMap extends StatefulWidget {
  const GeofenceMap({
    super.key,
    required this.latCtrl,
    required this.lngCtrl,
    required this.radiusCtrl,
  });

  final TextEditingController latCtrl;
  final TextEditingController lngCtrl;
  final TextEditingController radiusCtrl;

  @override
  State<GeofenceMap> createState() => _GeofenceMapState();
}

class _GeofenceMapState extends State<GeofenceMap> {
  final _map = MapController();
  LatLng? _lastCentre;

  LatLng? get _centre {
    final lat = double.tryParse(widget.latCtrl.text.trim());
    final lng = double.tryParse(widget.lngCtrl.text.trim());
    if (lat == null || lng == null) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    return LatLng(lat, lng);
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _pick(LatLng p) {
    widget.latCtrl.text = p.latitude.toStringAsFixed(6);
    widget.lngCtrl.text = p.longitude.toStringAsFixed(6);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final start = _centre ?? const LatLng(-6.175392, 106.827153);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 240,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            widget.latCtrl,
            widget.lngCtrl,
            widget.radiusCtrl,
          ]),
          builder: (context, _) {
            final centre = _centre;
            final radius = double.tryParse(widget.radiusCtrl.text.trim()) ?? 0;
            // Follow the centre when it was typed or set by "my location".
            if (centre != null && centre != _lastCentre) {
              _lastCentre = centre;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _map.move(centre, _map.camera.zoom);
              });
            }
            return FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: start,
                initialZoom: 17,
                onTap: (_, point) => _pick(point),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'id.ac.kampus.gedung_pintar',
                ),
                if (centre != null && radius > 0)
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: centre,
                        radius: radius,
                        useRadiusInMeter: true,
                        color: scheme.primary.withValues(alpha: 0.2),
                        borderColor: scheme.primary,
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                if (centre != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: centre,
                        width: 40,
                        height: 40,
                        alignment: Alignment.topCenter,
                        child: Icon(
                          Icons.location_on,
                          size: 40,
                          color: scheme.error,
                        ),
                      ),
                    ],
                  ),
                SimpleAttributionLayer(
                  builder: (_) => const Text('© OpenStreetMap'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
