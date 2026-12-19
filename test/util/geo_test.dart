import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mplusdelivery/util/geo.dart';

void main() {
  test('distance of identical points is zero', () {
    expect(calculateDistance(40.4093, 49.8671, 40.4093, 49.8671), closeTo(0, 0.001));
  });

  test('one degree of latitude is about 111.2 km', () {
    expect(calculateDistance(40, 49, 41, 49), closeTo(111195, 300));
  });

  test('distance is symmetric', () {
    final a = calculateDistance(40.4, 49.8, 40.5, 49.9);
    final b = calculateDistance(40.5, 49.9, 40.4, 49.8);
    expect(a, closeTo(b, 0.001));
  });

  test('accuracy follows the required precision', () {
    expect(accuracyForMeters(10), LocationAccuracy.best);
    expect(accuracyForMeters(50), LocationAccuracy.high);
    expect(accuracyForMeters(100), LocationAccuracy.high);
    expect(accuracyForMeters(500), LocationAccuracy.medium);
  });
}
