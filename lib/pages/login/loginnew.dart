import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_session_manager/flutter_session_manager.dart';
import 'package:http/http.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:uuid/uuid.dart';
import '../../theme/styles.dart';
import '../../util/api.dart';
import '../../util/returnmessages.dart';
import '../../util/utils.dart';
import '../../model/userparams.dart';
import '../../widgets/widgets.dart';

class LoginNew extends StatefulWidget {
  const LoginNew({super.key});

  @override
  State<LoginNew> createState() => _LoginState();
}

class _LoginState extends State<LoginNew> {
  TextEditingController txtUsername = TextEditingController(),
      txtPassword = TextEditingController();
  String version = '';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    checkSession();
  }

  checkSession() async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    version = packageInfo.version;

    UserParams userParams =
        UserParams(companyDataList: [], selectedCompanyIndex: 0);
    try {
      userParams =
          UserParams.fromJson(await SessionManager().get("M+Delivery"));
    } catch (e) {
      e.toString();
    }
    if (userParams.companyDataList.isNotEmpty) {
      bool isTokenExpired = JwtDecoder.isExpired(userParams
          .companyDataList[userParams.selectedCompanyIndex].userToken);
      if (isTokenExpired) {
        await SessionManager().destroy();
      } else {
        CompanyData companyData =
            userParams.companyDataList[userParams.selectedCompanyIndex];
        switch (companyData.userRoll) {
          case 0:
          case 1:
            if (mounted) Navigator.pushNamed(context, '/backoffice');
            break;
          case 2:
            if (mounted) Navigator.pushNamed(context, '/delivery');
        }
      }
    }
    setState(() {
      isLoading = false;
    });
  }

  checkLoginAndOpenMainPage(String mail, String password) async {
    String applicationID = 'a352bdd0-6516-11ef-a7be-22e04ca4310b';
    String licenseURL = 'http://10.100.10.2:7023/api/Tokens/GetToken';
    String serverURL = await getServerURLForWeb();
    String mainURl = kIsWeb ? serverURL + 'Tokens/GetToken' : licenseURL;
    String result = "";
    var uuid = const Uuid();
    String uuid_ = uuid.v6().replaceAll('-', '');

    var passBytes = utf8.encode(password);
    var passSha1 = sha1.convert(passBytes);
    String parametr = '${mail}_|_${passSha1}_|_$applicationID';
    if (!kIsWeb) {
      try {
        String licenseKey = await Utils().readFromFile();
        licenseKey = Utils().decryptData(licenseKey, 'delivery');
        if (licenseKey != '') {
          parametr += '_|_' + licenseKey;
        }
      } catch (e) {}
    }

    parametr = Utils().encryptData(parametr, uuid_);

    Map body = {"param": parametr, "processId": uuid_};
    Response response = await API().getAuthorization_(mainURl, body);
    if (!context.mounted) return;
    if (response.statusCode == 200) {
      var responseData = jsonDecode(response.body);
      List<CompanyData> companyDataList = [];
      if (kIsWeb) {
        List tokenList = responseData as List;
        tokenList.map((e) {
          String token = Utils().decryptData(e['token'], uuid_);
          Map<String, dynamic> decodedToken = JwtDecoder.decode(token);

          CompanyData companyData = CompanyData(
              userToken: token,
              userUID: decodedToken["UserGuid"],
              userFullName: decodedToken["UserFullName"],
              userRoll: int.parse(decodedToken["UserRoll"]),
              userCompanyName: e['firmName'],
              serverName: serverURL);

          companyDataList.add(companyData);
        }).toList();
      } else {
        String licUserUUID = responseData['licUserGuid'];
        String licLastLoginDate = responseData['usrLastLoginDate'];
        String token = Utils().decryptData(responseData['token'], uuid_);
        Map<String, dynamic> decodedToken = JwtDecoder.decode(token);
        CompanyData companyData = CompanyData(
            userToken: token,
            userUID: decodedToken["UserGuid"],
            userFullName: decodedToken["UserFullName"],
            userRoll: int.parse(decodedToken["UserRoll"]),
            userCompanyName: decodedToken['DbKey'],
            serverName: responseData['apiURL'] + '/api/');

        companyDataList.add(companyData);

        // Write to File
        String licenseKey = licUserUUID + '_|_' + licLastLoginDate;
        licenseKey = Utils().encryptData(licenseKey, 'delivery');
        Utils().writeToFile(licenseKey);
      }
      UserParams userParams =
          UserParams(companyDataList: companyDataList, selectedCompanyIndex: 0);
      result = "Uğurlu giriş!";
      await SessionManager().set("M+Delivery", userParams);
      if (!mounted) return;
      if (userParams.companyDataList[0].userRoll == 2) {
        Navigator.pushNamed(context, '/delivery');
      } else {
        Navigator.pushNamed(context, '/backoffice');
      }
    } else if (response.statusCode == 400) {
      txtPassword.clear();
      result = "İstifadəçi və ya şifrə yanlışdır!";
    } else if (response.statusCode == 409) {
      result = response.body.toString();
    } else {
      result = "Xəta baş verdi!";
    }
    if (mounted) {
      ReturnMessages(context)
          .showSnackBar( result, response.statusCode == 200 ? 1 : 0);
    }
  }

  Future<String> getServerURLForWeb() async {
    String serverURL = '';
    if (kIsWeb) {
      final jsonString = await DefaultAssetBundle.of(context)
          .loadString('settings/config.json');
      final dynamic jsonMap = jsonDecode(jsonString);
      serverURL = jsonMap['server'] + '/api/';
    }
    return serverURL;
  }

  void login() async {
    checkLoginAndOpenMainPage(txtUsername.text, txtPassword.text);
  }

  @override
  Widget build(BuildContext context) {
    return !isLoading
        ? Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                  image: AssetImage('assets/login.png'), fit: BoxFit.cover),
            ),
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.only(left: 35, top: 40),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'M+ Delivery',
                              style: TextStyle(
                                  color: Color(0xff24496b),
                                  fontSize: 43,
                                  fontWeight: FontWeight.bold),
                            ),
                            Container()
                          ],
                        ),
                      ),
                      const Expanded(child: SizedBox()),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        child: Container(
                          decoration: BoxDecoration(
                              color: Styles.scaffoldBackgroundColorLightMode
                                  .withAlpha(225),
                              borderRadius: BorderRadius.circular(20)),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 0, vertical: 30),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                margin:
                                    const EdgeInsets.only(left: 25, right: 25),
                                child: Column(
                                  children: [
                                    Widgets().getTextFormField(
                                        txtUsername,
                                        (newValue) {},
                                        [],
                                        Icons.person,
                                        'İstifadəçi',
                                        'İstifadəçi adınızı daxil edin',
                                        false,
                                        false),
                                    const SizedBox(
                                      height: 20,
                                    ),
                                    Widgets().getTextFormField(
                                        txtPassword,
                                        (newValue) => login(),
                                        [],
                                        Icons.password,
                                        'Şifrə',
                                        'Şifrənizi daxil edin',
                                        false,
                                        true),
                                    const SizedBox(
                                      height: 25,
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'Daxil ol',
                                          style: TextStyle(
                                              fontSize: 27,
                                              fontWeight: FontWeight.w700),
                                        ),
                                        CircleAvatar(
                                          radius: 30,
                                          backgroundColor:
                                              Styles.defaultWidgetForeColor,
                                          child: IconButton(
                                              color: Colors.white,
                                              onPressed: () {
                                                login();
                                              },
                                              icon: const Icon(
                                                Icons.arrow_forward,
                                              )),
                                        )
                                      ],
                                    ),
                                    const SizedBox(
                                      height: 30,
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        TextButton(
                                          onPressed: () {
                                            //Navigator.pushNamed(context, '/register');
                                          },
                                          style: const ButtonStyle(),
                                          child: const Text(
                                            'Qeydiyyat',
                                            textAlign: TextAlign.left,
                                            style: TextStyle(
                                                decoration:
                                                    TextDecoration.underline,
                                                color: Color(0xff4c505b),
                                                fontSize: 16),
                                          ),
                                        ),
                                        TextButton(
                                            onPressed: () {},
                                            child: const Text(
                                              'Şifrəmi unutdum',
                                              style: TextStyle(
                                                decoration:
                                                    TextDecoration.underline,
                                                color: Color(0xff4c505b),
                                                fontSize: 16,
                                              ),
                                            )),
                                      ],
                                    )
                                  ],
                                ),
                              )
                            ],
                          ),
                        ),
                      ),
                      const Expanded(child: SizedBox()),
                      Center(
                        child: Text(
                          version,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        : Container();
  }
}
