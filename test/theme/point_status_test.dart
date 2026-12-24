import 'package:flutter_test/flutter_test.dart';
import 'package:mplusdelivery/theme/point_status.dart';

void main() {
  test('server codes map to statuses', () {
    expect(PointStatus.fromCode(0), PointStatus.waiting);
    expect(PointStatus.fromCode(1), PointStatus.onTheWay);
    expect(PointStatus.fromCode(2), PointStatus.atAddress);
  });

  test('each status offers the next step', () {
    expect(PointStatus.values.map((s) => s.actionLabel),
        ['Yola başla', 'Ünvana çatdım', 'Təhvil ver']);
  });
}
