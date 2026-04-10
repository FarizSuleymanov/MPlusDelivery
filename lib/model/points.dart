import 'dart:convert';

List<Point> pointsFromJson(String str) =>
    List<Point>.from(json.decode(str).map((x) => Point.fromJson(x)));

String pointsToJson(List<Point> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class Point {
  String sharingHeaderGuid;
  String clientCode;
  String clientName;
  double clientLatitude;
  double clientLongitude;
  int status;
  int distance;
  bool hasPassedFiche;

  Point(
      {required this.sharingHeaderGuid,
      required this.clientCode,
      required this.clientName,
      required this.clientLatitude,
      required this.clientLongitude,
      required this.status,
      required this.distance,
      required this.hasPassedFiche});

  factory Point.fromJson(Map<String, dynamic> json) => Point(
        sharingHeaderGuid: json["sharingHeaderGuid"],
        clientCode: json["clientCode"],
        clientName: json["clientName"],
        clientLatitude: json["clientLatitude"].toDouble(),
        clientLongitude: json["clientLongitude"].toDouble(),
        status: json["status"],
        distance: json["distance"],
        hasPassedFiche: json["hasPassedFiche"],
      );

  Map<String, dynamic> toJson() => {
        "sharingHeaderGuid": sharingHeaderGuid,
        "clientCode": clientCode,
        "clientName": clientName,
        "clientLatitude": clientLatitude,
        "clientLongitude": clientLongitude,
        "status": status,
        "distance": distance,
        "hasPassedFiche": hasPassedFiche,
      };
}
