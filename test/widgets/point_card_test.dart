import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mplusdelivery/model/points.dart';
import 'package:mplusdelivery/theme/app_theme.dart';
import 'package:mplusdelivery/widgets/point_card.dart';

Point point({bool passed = false}) => Point(
    sharingHeaderGuid: 'g',
    clientCode: 'c',
    clientName: 'Araz Market',
    clientLatitude: 0,
    clientLongitude: 0,
    status: 1,
    distance: 3,
    hasPassedFiche: passed);

void main() {
  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('shows name, distance and badge (${theme.brightness.name})',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          theme: theme,
          home: Scaffold(
              body: PointCard(point: point(), badge: const Text('badge')))));

      expect(find.text('Araz Market'), findsOneWidget);
      expect(find.text('Məsafə: ~3 km'), findsOneWidget);
      expect(find.text('badge'), findsOneWidget);
      expect(find.text('Ötürülmüş qaimə'), findsNothing);
    });
  }

  testWidgets('marks a point with a passed fiche', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PointCard(
                point: point(passed: true), badge: const SizedBox()))));

    expect(find.text('Ötürülmüş qaimə'), findsOneWidget);
  });
}
