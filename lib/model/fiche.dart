import 'dart:typed_data';

/// Builds the fiche list from the already-decoded JSON array (null/non-list gives an empty list).
List<Fiche> ficheFromJson(dynamic json) => json is List
    ? List<Fiche>.from(json.map((x) => Fiche.fromJson(x as Map<String, dynamic>)))
    : <Fiche>[];

class Fiche {
  /// Logo qaimes have only a number (kept in [series]); [number] is then 0.
  String get title => number == 0
      ? 'Nömrə: $series'
      : 'Seriya: $series Sıra: $number';

  int ficheType;
  String sharingLineGuid;
  String series;
  int number;
  double total;
  bool hasPassedFiche;
  List<PointFicheDetail> pointFicheDetails;
  List<Uint8List> pointFicheImages = [];

  Fiche({
    required this.ficheType,
    required this.sharingLineGuid,
    required this.series,
    required this.number,
    required this.total,
    required this.pointFicheDetails,
    required this.hasPassedFiche,
  });

  factory Fiche.fromJson(Map<String, dynamic> json) => Fiche(
        ficheType: json["ficheType"],
        sharingLineGuid: json["sharingLineGuid"],
        series: json["series"],
        number: json["number"],
        total: (json["total"] as num?)?.toDouble() ?? 0,
        hasPassedFiche: json["hasPassedFiche"],
        pointFicheDetails: List<PointFicheDetail>.from(
            json["pointFicheDetails"].map((x) => PointFicheDetail.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "ficheType": ficheType,
        "sharingLineGuid": sharingLineGuid,
        "series": series,
        "number": number,
        "total": total,
        "hasPassedFiche": hasPassedFiche,
        "pointFicheDetails":
            List<dynamic>.from(pointFicheDetails.map((x) => x.toJson())),
      };
}

class PointFicheDetail {
  int lineNo;
  String itemCode;
  String itemName;
  double amount;
  double deliveredAmount;
  String unit;
  double lineTotal;
  int orderRecNo;

  PointFicheDetail(
      {required this.lineNo,
      required this.itemCode,
      required this.itemName,
      required this.amount,
      required this.deliveredAmount,
      required this.unit,
      required this.lineTotal,
      required this.orderRecNo});

  factory PointFicheDetail.fromJson(Map<String, dynamic> json) =>
      PointFicheDetail(
        lineNo: json["lineNo"],
        itemCode: json["itemCode"],
        itemName: json["itemName"],
        amount: (json["amount"] as num?)?.toDouble() ?? 0,
        deliveredAmount: (json["deliveredAmount"] as num?)?.toDouble() ?? 0,
        unit: json["unit"],
        lineTotal: (json["lineTotal"] as num?)?.toDouble() ?? 0,
        orderRecNo: json["orderRecNo"],
      );

  Map<String, dynamic> toJson() => {
        "lineNo": lineNo,
        "itemCode": itemCode,
        "itemName": itemName,
        "amount": amount,
        "deliveredAmount": deliveredAmount,
        "unit": unit,
        "lineTotal": lineTotal,
        "orderRecNo": orderRecNo,
      };
}
