import 'dart:convert';

List<Car> carFromJson(String str) =>
    List<Car>.from(json.decode(str).map((x) => Car.fromJson(x)));

String carToJson(List<Car> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class Car {
  String carGuid;
  String carDriver;
  String carNumber;
  List<Fiche> carFiches;

  Car({
    required this.carGuid,
    required this.carDriver,
    required this.carNumber,
    required this.carFiches,
  });

  factory Car.fromJson(Map<String, dynamic> json) => Car(
        carGuid: json["carGuid"],
        carDriver: json["carDriver"],
        carNumber: json["carNumber"],
        carFiches:
            List<Fiche>.from(json["carFiches"].map((x) => Fiche.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "carGuid": carGuid,
        "carDriver": carDriver,
        "carNumber": carNumber,
        "carFiches": List<dynamic>.from(carFiches.map((x) => x.toJson())),
      };

  double get carWeight {
    final totalWeight =
        carFiches.fold<double>(0, (prev, item) => prev + item.ficheWeight);
    return double.parse((totalWeight).toStringAsFixed(2));
  }
}

class Fiche {
  String sharingLineGuid;
  String clientCode;
  String clientDescription;
  double clientLatitude;
  double clientLongitude;
  String ficheSeries;
  int ficheNumber;
  double ficheTotal;
  double ficheWeight;
  String complationType = '';
  int distance;
  int status;
  String? sharingCode = '';
  String? sharingDate = '';
  String? mikroOrderDate = '';
  String? mikroFicheDate = '';
  String? mikroInvoiceDate = '';
  bool checked = false;
  int ficheType;

  Fiche({
    required this.sharingLineGuid,
    required this.clientCode,
    required this.clientDescription,
    required this.clientLatitude,
    required this.clientLongitude,
    required this.ficheSeries,
    required this.ficheNumber,
    required this.ficheTotal,
    required this.ficheWeight,
    required this.complationType,
    required this.distance,
    required this.status,
    required this.sharingCode,
    required this.sharingDate,
    required this.mikroOrderDate,
    required this.mikroFicheDate,
    required this.mikroInvoiceDate,
    required this.ficheType
  });

  factory Fiche.fromJson(Map<String, dynamic> json) => Fiche(
        sharingLineGuid: json["sharingLineGuid"],
        clientCode: json["clientCode"],
        clientDescription: json["clientDescription"],
        clientLatitude: json["clientLatitude"]?.toDouble(),
        clientLongitude: json["clientLongitude"]?.toDouble(),
        ficheSeries: json["ficheSeries"],
        ficheNumber: json["ficheNumber"],
        ficheTotal: json["ficheTotal"].toDouble(),
        ficheWeight: json["ficheWeight"].toDouble(),
        complationType: json["complationType"],
        distance: json["distance"],
        status: json["status"],
        sharingCode: json["sharingCode"],
        sharingDate: json["sharingDate"],
        mikroOrderDate: json["mikroOrderDate"],
        mikroFicheDate: json["mikroFicheDate"],
        mikroInvoiceDate: json["mikroInvoiceDate"],
    ficheType: json["ficheType"],
      );

  Map<String, dynamic> toJson() => {
        "sharingLineGuid": sharingLineGuid,
        "clientCode": clientCode,
        "clientDescription": clientDescription,
        "clientLatitude": clientLatitude,
        "clientLongitude": clientLongitude,
        "ficheSeries": ficheSeries,
        "ficheNumber": ficheNumber,
        "ficheTotal": ficheTotal,
        "ficheWeight": ficheWeight,
        "complationType": complationType,
        "distance": distance,
        "status": status,
        "sharingCode": sharingCode,
        "sharingDate": sharingDate,
        "mikroOrderDate": mikroOrderDate,
        "mikroFicheDate": mikroFicheDate,
        "mikroInvoiceDate": mikroInvoiceDate,
        "ficheType": ficheType,
      };
}

class SharingData {
  String sharingHeaderGuid;
  String userGuid;
  String code;
  String description;
  String date;
  int operationType;
  List<Car> cars;

  SharingData(
      {required this.sharingHeaderGuid,
      required this.userGuid,
      required this.code,
      required this.description,
      required this.date,
      required this.operationType,
      required this.cars});

  factory SharingData.fromJson(Map<String, dynamic> json) => SharingData(
        sharingHeaderGuid: json["sharingHeaderGuid"],
        userGuid: json["userGuid"],
        code: json["code"],
        description: json["description"],
        date: json["date"],
        operationType: json["operationType"],
        cars: List<Car>.from(json["cars"].map((x) => Car.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "sharingHeaderGuid": sharingHeaderGuid,
        "userGuid": userGuid,
        "code": code,
        "description": description,
        "date": date,
        "operationType": operationType,
        "cars": List<Map<String, dynamic>>.from(cars.map((x) => x.toJson())),
      };
}
