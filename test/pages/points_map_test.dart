import 'dart:convert';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mplusdelivery/model/points.dart';
import 'package:mplusdelivery/widgets/map_point_sheet.dart';
import 'package:mplusdelivery/widgets/points_map.dart';

/// A 1x1 image instead of network tiles.
class _BlankTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='));
}

Point point(String name, double lat, double lng) => Point(
    sharingHeaderGuid: 'g',
    clientCode: name,
    clientName: name,
    clientLatitude: lat,
    clientLongitude: lng,
    status: 0,
    distance: 3,
    hasPassedFiche: false);

Future<void> pump(WidgetTester tester, List<Point> points,
        {void Function(Point)? onTap}) =>
    tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PointsMap(
                points: points,
                tileProvider: _BlankTiles(),
                onTapPoint: onTap ?? (_) {}))));

void main() {
  testWidgets('pins points with coordinates and counts the others',
      (tester) async {
    Point? tapped;
    await pump(tester, [point('Araz', 40.40, 49.85), point('Bravo', 0, 0)],
        onTap: (p) => tapped = p);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.location_pin), findsOneWidget);
    expect(
        find.textContaining('1 mağazanın koordinatı yoxdur'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.location_pin));
    await tester.pumpAndSettle();
    expect(tapped?.clientName, 'Araz');
  });

  testWidgets('explains an empty map', (tester) async {
    await pump(tester, [point('Bravo', 0, 0)]);

    expect(find.byType(FlutterMap), findsNothing);
    expect(find.textContaining('koordinatı yoxdur'), findsOneWidget);
  });

  testWidgets('the sheet navigates without changing the status',
      (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MapPointSheet(
                point: point('Araz', 40.4, 49.85),
                busy: false,
                onWaze: () => calls.add('waze'),
                onAction: () => calls.add('action')))));

    await tester.tap(find.text('Waze ilə get'));
    expect(calls, ['waze']);
    await tester.tap(find.text('Yola başla'));
    expect(calls, ['waze', 'action']);
  });
}
