import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mplusdelivery/model/order_report.dart';
import 'package:mplusdelivery/model/points.dart';
import 'package:mplusdelivery/pages/delivery/home.dart';

Point point(int status) => Point(
    sharingHeaderGuid: 'g',
    clientCode: 'c',
    clientName: 'Araz Market',
    clientLatitude: 0,
    clientLongitude: 0,
    status: status,
    distance: 3,
    hasPassedFiche: false);

Widget view(
        {Point? next,
        bool failed = false,
        bool busy = false,
        void Function(Point)? onAction}) =>
    MaterialApp(
        home: Scaffold(
            body: HomeView(
      name: 'Elvin',
      date: DateTime(2026, 12, 24),
      menu: const SizedBox(),
      report: const OrderReport(waiting: 6, onTheWay: 1, delivered: 5),
      reportFailed: false,
      nextPoint: next,
      loadingLabel: null,
      pointsFailed: failed,
      busy: busy,
      onAction: onAction ?? (_) {},
      onRetry: () {},
      onShowOrders: () {},
    )));

void main() {
  testWidgets('shows progress and sends the next action', (tester) async {
    Point? acted;
    await tester
        .pumpWidget(view(next: point(1), onAction: (p) => acted = p));

    expect(find.text('24 dekabr, cümə axşamı'), findsOneWidget);
    expect(find.text('5 / 12'), findsOneWidget);
    await tester.tap(find.text('Ünvana çatdım'));
    expect(acted?.clientName, 'Araz Market');
    expect(find.byTooltip('Waze'), findsOneWidget);
  });

  testWidgets('a waiting point offers to start, without Waze', (tester) async {
    await tester.pumpWidget(view(next: point(0)));

    expect(find.text('Yola başla'), findsOneWidget);
    expect(find.byTooltip('Waze'), findsNothing);
  });

  testWidgets('the action is disabled while busy', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
        view(next: point(0), busy: true, onAction: (_) => calls++));
    await tester.tap(find.text('Yola başla'));

    expect(calls, 0);
  });

  testWidgets('offers a retry when the points failed to load', (tester) async {
    await tester.pumpWidget(view(failed: true));

    expect(find.text('Növbəti ünvan yüklənmədi'), findsOneWidget);
    expect(find.text('Yenidən cəhd et'), findsOneWidget);
  });
}
