import 'package:flutter_test/flutter_test.dart';
import 'package:mplusdelivery/model/order_report.dart';

void main() {
  test('reads the server names and leaves deleted orders out of the total', () {
    final r = OrderReport.fromJson([
      {'name': 'Gözləyən', 'order': 6},
      {'name': 'Yolda', 'order': 1},
      {'name': 'Bitmiş', 'order': 5},
      {'name': 'Silinmiş', 'order': 2},
    ]);

    expect((r.waiting, r.onTheWay, r.atAddress, r.delivered, r.moved),
        (6, 1, 0, 5, 0));
    expect(r.total, 12);
  });

  test('empty answer gives zeros', () {
    expect(OrderReport.fromJson(null).total, 0);
  });
}
