import 'dart:math';
import 'package:geolocator/geolocator.dart';

/// Great-circle (haversine) distance in meters.
double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
  const p = 0.017453292519943295; // pi / 180
  final a = 0.5 -
      cos((lat2 - lat1) * p) / 2 +
      cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
  return 12742 * asin(sqrt(a)) * 1000;
}

/// GPS accuracy to request for a required precision of [meters] (the GPSAccuracy setting).
LocationAccuracy accuracyForMeters(int meters) {
  if (meters <= 20) return LocationAccuracy.best;
  if (meters <= 100) return LocationAccuracy.high;
  return LocationAccuracy.medium;
}
