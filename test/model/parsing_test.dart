import 'package:flutter_test/flutter_test.dart';
import 'package:mplusdelivery/model/fiche.dart';
import 'package:mplusdelivery/model/points.dart';

void main() {
  test('pointsFromJson parses a decoded list; null or wrong shape gives empty', () {
    final points = pointsFromJson([
      {
        'sharingHeaderGuid': 'g',
        'clientCode': 'C1',
        'clientName': 'Client',
        'clientLatitude': 40,
        'clientLongitude': 49.5,
        'status': 1,
        'distance': 3,
        'hasPassedFiche': false,
      }
    ]);
    expect(points.single.clientLatitude, 40.0);
    expect(points.single.clientLongitude, 49.5);
    expect(points.single.status, 1);
    expect(pointsFromJson(null), isEmpty);
    expect(pointsFromJson({'a': 1}), isEmpty);
  });

  test('ficheFromJson parses details; images are not serialized', () {
    final fiches = ficheFromJson([
      {
        'ficheType': 1,
        'sharingLineGuid': 'l',
        'series': 'A',
        'number': 7,
        'total': 12,
        'hasPassedFiche': false,
        'pointFicheDetails': [
          {
            'lineNo': 0,
            'itemCode': 'X',
            'itemName': 'Item',
            'amount': 2,
            'deliveredAmount': 1.5,
            'unit': 'pcs',
            'lineTotal': 4,
            'orderRecNo': 9,
          }
        ],
      }
    ]);
    final f = fiches.single;
    expect(f.total, 12.0);
    expect(f.pointFicheDetails.single.deliveredAmount, 1.5);
    final json = f.toJson();
    expect(json.containsKey('pointFicheImages'), isFalse);
    expect((json['pointFicheDetails'] as List).length, 1);
    expect(ficheFromJson(null), isEmpty);
  });
}
