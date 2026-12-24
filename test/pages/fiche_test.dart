import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mplusdelivery/model/fiche.dart';
import 'package:mplusdelivery/pages/delivery/fichedetail.dart';
import 'package:mplusdelivery/widgets/fiche_card.dart';

PointFicheDetail line(double amount, double delivered) => PointFicheDetail(
    lineNo: 0,
    itemCode: '1',
    itemName: 'Pomidor pastası',
    amount: amount,
    deliveredAmount: delivered,
    unit: 'ədəd',
    lineTotal: 25,
    orderRecNo: 0);

Fiche fiche(List<PointFicheDetail> lines) => Fiche(
    ficheType: 1,
    sharingLineGuid: 'g',
    series: 'MPP',
    number: 1,
    total: 25,
    pointFicheDetails: lines,
    hasPassedFiche: false);

Future<void> open(WidgetTester tester, Fiche f, {bool readOnly = false}) =>
    tester.pumpWidget(
        MaterialApp(home: FicheDetail(f, readOnly, false, 'client')));

void main() {
  testWidgets('steppers change the amount within 0..ordered', (tester) async {
    final l = line(2.5, 2.5);
    await open(tester, fiche([l]));

    await tester.tap(find.byTooltip('Azalt'));
    await tester.pump();
    expect(l.deliveredAmount, 1.5);
    expect(find.text('Natamam'), findsOneWidget);

    await tester.tap(find.byTooltip('Artır'));
    await tester.pump();
    expect(l.deliveredAmount, 2.5);
    expect(find.text('Natamam'), findsNothing);
  });

  testWidgets('"Alınmadı" sets the line to zero', (tester) async {
    final l = line(10, 10);
    await open(tester, fiche([l]));

    await tester.tap(find.text('Alınmadı'));
    await tester.pump();

    expect(l.deliveredAmount, 0);
    expect(find.text('0 / 10 ədəd'), findsOneWidget);
    expect(find.text('Təhvil alınmadı'), findsOneWidget);
  });

  testWidgets('a read-only invoice has no actions', (tester) async {
    await open(tester, fiche([line(10, 10)]), readOnly: true);

    expect(find.byTooltip('Azalt'), findsNothing);
    expect(find.text('Təhvil ver'), findsNothing);
  });

  testWidgets('invoice card exposes every action', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FicheCard(
      fiche: fiche([line(1, 1)]),
      onOpen: () => calls.add('open'),
      onDeliverAll: () => calls.add('all'),
      onDeliverPart: () => calls.add('part'),
      onMove: () => calls.add('move'),
      onDelete: () => calls.add('delete'),
    ))));

    await tester.tap(find.text('Tam təhvil'));
    await tester.tap(find.text('Natamam təhvil'));
    for (final item in ['Növbəti günə ötür', 'Sil']) {
      await tester.tap(find.byTooltip('Digər əməliyyatlar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      await tester.pumpAndSettle();
    }

    expect(calls, ['all', 'part', 'move', 'delete']);
  });
}
