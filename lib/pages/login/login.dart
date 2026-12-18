import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_session_manager/flutter_session_manager.dart';
import 'package:http/http.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../theme/styles.dart';
import '../../util/api.dart';
import '../../util/returnmessages.dart';
import '../../util/utils.dart';
import '../../model/userparams.dart';
import '../../widgets/widgets.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  TextEditingController txtUsername = TextEditingController();
  TextEditingController txtPassword = TextEditingController();
  String serverName = '', version = '';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    getServerNameAndCheckSession();
  }

  getServerNameAndCheckSession() async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    version = packageInfo.version;

    if (kIsWeb) {
      final jsonString = await DefaultAssetBundle.of(context)
          .loadString('settings/config.json');
      final dynamic jsonMap = jsonDecode(jsonString);
      serverName = jsonMap['server'];
    } else {
      final prefs = await SharedPreferences.getInstance();
      try {
        serverName = prefs.getString('server')!;
      } catch (e) {
        serverName = '';
      }
    }

    if (serverName == '' && mounted) {
      Navigator.pushNamed(context, '/settings');
    }
    serverName = '$serverName/api/';

    // Check Session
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
    String result = "";
    var uuid = const Uuid();
    String uuid_ = uuid.v6().replaceAll('-', '');

    var passBytes = utf8.encode(password);
    var passSha1 = sha1.convert(passBytes);

    String parametr = '${mail}_|_${passSha1}';
    parametr = Utils().encryptData(parametr, uuid_);

    String url = "${serverName}Tokens/GetToken";
    Map body = {"param": parametr, "processId": uuid_};
    Response response = await API().getAuthorization_(url, body);
    if (!context.mounted) return;
    if (response.statusCode == 200) {
      List tokenList = jsonDecode(response.body) as List;
      List<CompanyData> companyDataList = [];

      tokenList.map((e) {
        String token = Utils().decryptData(e['token'], uuid_);
        Map<String, dynamic> decodedToken = JwtDecoder.decode(token);

        CompanyData companyData = CompanyData(
            userToken: token,
            userUID: decodedToken["UserGuid"],
            userFullName: decodedToken["UserFullName"],
            userRoll: int.parse(decodedToken["UserRoll"]),
            userCompanyName: e['firmName'],
            serverName: serverName);

        companyDataList.add(companyData);
      }).toList();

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
    } else {
      result = "Xəta baş verdi!";
    }
    if (mounted) {
      ReturnMessages(context)
          .showSnackBar( result, response.statusCode == 200 ? 1 : 0);
    }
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
                            !kIsWeb
                                ? IconButton(
                                    onPressed: () {
                                      Navigator.pushNamed(context, '/settings');
                                    },
                                    icon: const Icon(
                                      Icons.settings,
                                      color: Colors.white,
                                      size: 40,
                                    ))
                                : Container()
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
                          style: TextStyle(color: Colors.white),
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
