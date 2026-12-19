/// Builds the point list from the already-decoded JSON array (null/non-list gives an empty list).
List<Point> pointsFromJson(dynamic json) => json is List
    ? List<Point>.from(json.map((x) => Point.fromJson(x as Map<String, dynamic>)))
    : <Point>[];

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
        clientLatitude: (json["clientLatitude"] as num).toDouble(),
        clientLongitude: (json["clientLongitude"] as num).toDouble(),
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
