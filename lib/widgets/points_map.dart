import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import '../model/points.dart';
import '../theme/point_status.dart';
import 'state_view.dart';

/// Active points on an OpenStreetMap map (free tiles, the same source as the BackOffice).
class PointsMap extends StatelessWidget {
  const PointsMap({
    required this.points,
    required this.onTapPoint,
    this.driver,
    this.tileProvider,
    super.key,
  });

  final List<Point> points;
  final void Function(Point point) onTapPoint;

  /// The driver's position at the last load.
  final LatLng? driver;

  /// Replaces the network tiles (tests).
  final TileProvider? tileProvider;

  /// Clients without saved coordinates come as 0/0.
  static bool hasLocation(Point p) =>
      p.clientLatitude != 0 &&
      p.clientLongitude != 0 &&
      p.clientLatitude.abs() <= 90 &&
      p.clientLongitude.abs() <= 180;

  static const _waitingColor = Color(0xff374151);

  @override
  Widget build(BuildContext context) {
    final shown = points.where(hasLocation).toList();
    final hidden = points.length - shown.length;
    final note = hidden == 0
        ? null
        : '$hidden mağazanın koordinatı yoxdur, siyahıda baxın';
    if (shown.isEmpty) {
      return StateView(
          icon: Icons.location_off,
          message: note ?? 'Xəritədə göstəriləcək nöqtə yoxdur');
    }

    LatLng at(Point p) => LatLng(p.clientLatitude, p.clientLongitude);
    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(
            initialCameraFit: CameraFit.coordinates(
              coordinates: [
                for (final p in shown) at(p),
                if (driver != null) driver!
              ],
              padding: const EdgeInsets.all(48),
              maxZoom: 15,
            ),
            interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'mplusdelivery',
              tileProvider: tileProvider,
            ),
            MarkerLayer(
              markers: [
                if (driver != null)
                  Marker(
                    point: driver!,
                    child: const Icon(Icons.my_location,
                        color: Colors.blue, semanticLabel: 'Sizin yeriniz'),
                  ),
                for (final p in shown)
                  Marker(
                    point: at(p),
                    width: 48,
                    height: 48,
                    // The tip of the pin is on the point.
                    alignment: Alignment.topCenter,
                    child: GestureDetector(
                      onTap: () => onTapPoint(p),
                      child: Icon(Icons.location_pin,
                          size: 48,
                          color: PointStatus.fromCode(p.status).color ??
                              _waitingColor,
                          semanticLabel: p.clientName),
                    ),
                  ),
              ],
            ),
            // Required by the OpenStreetMap tile licence.
            const Align(
              alignment: Alignment.bottomLeft,
              child: ColoredBox(
                color: Colors.white70,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text('© OpenStreetMap',
                      style: TextStyle(fontSize: 11, color: Colors.black)),
                ),
              ),
            ),
          ],
        ),
        if (note != null)
          Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(note, textAlign: TextAlign.center),
              ),
            ),
          ),
      ],
    );
  }
}
