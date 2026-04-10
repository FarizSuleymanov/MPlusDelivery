class CompanyData {
  CompanyData({
    required this.userToken,
    required this.userUID,
    required this.userFullName,
    required this.userRoll,
    required this.userCompanyName,
    required this.serverName,
  });

  late final String userToken;
  late final String userUID;
  late final String userFullName;
  late final int userRoll;
  late final String userCompanyName;
  late final String serverName;

  factory CompanyData.fromJson(Map<String, dynamic> json) => CompanyData(
        userToken: json["userToken"],
        userUID: json["userUID"],
        userCompanyName: json["userCompanyName"],
        userFullName: json["userFullName"],
        userRoll: json["userRoll"],
        serverName: json["serverName"],
      );

  Map<String, dynamic> toJson() => {
        "userToken": userToken,
        "userUID": userUID,
        "userCompanyName": userCompanyName,
        "userFullName": userFullName,
        "userRoll": userRoll,
        "serverName": serverName
      };
}

class UserParams {
  UserParams({required this.companyDataList,
  required this.selectedCompanyIndex});

  late final List<CompanyData> companyDataList;
  int selectedCompanyIndex;

  factory UserParams.fromJson(Map<String, dynamic> json) => UserParams(
        companyDataList: List<CompanyData>.from(
            json["companyDataList"].map((x) => CompanyData.fromJson(x))),
    selectedCompanyIndex: json['selectedCompanyIndex']
      );

  Map<String, dynamic> toJson() => {
        "companyDataList": List<Map<String, dynamic>>.from(
            companyDataList.map((x) => x.toJson())),
    'selectedCompanyIndex':selectedCompanyIndex
      };
}
