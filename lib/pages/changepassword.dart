import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart';
import 'package:mplusdelivery/util/returnmessages.dart';
import '../model/userparams.dart';
import '../theme/styles.dart';
import '../util/api.dart';
import '../widgets/widgets.dart';

class ChangePassword extends StatefulWidget {
  final CompanyData companyData;
  const ChangePassword(this.companyData, {super.key});

  @override
  State<ChangePassword> createState() => _ChangePasswordState();
}

class _ChangePasswordState extends State<ChangePassword> {
  final TextEditingController txtOldPassword = TextEditingController();
  final TextEditingController txtNewPassword = TextEditingController();
  final TextEditingController txtNewControlPassword = TextEditingController();

  checkPassword() {
    String message = '';
    if (txtOldPassword.text == '') {
      message = 'Köhnə şifrə daxil etməlisiniz!';
    } else if (txtNewPassword.text == '') {
      message = 'Yeni şifrə daxil etməlisiz!';
    } else if (txtNewControlPassword.text == '') {
      message = 'Yeni şifrə(təkrar) daxil etməlisiz!';
    } else if (txtNewPassword.text != txtNewControlPassword.text) {
      message = 'Yeni şifrə və təkrarı bir-birilə uyğun deyil!';
    }
    if (message != '') {
      ReturnMessages(context).showSnackBar( message, 0);
    } else {
      changePassword(
          widget.companyData.userUID, txtOldPassword.text, txtNewPassword.text);
    }
  }

  getPasswordSha1(String password) {
    var passBytes = utf8.encode(password);
    var passSha1 = sha1.convert(passBytes);
    return passSha1.toString();
  }

  changePassword(
      String userId, String userOldPassword, String userNewPassword) async {
    Map body_ = {
      "userGuid": userId,
      "oldPassword": getPasswordSha1(userOldPassword),
      "newPassword": getPasswordSha1(userNewPassword)
    };
    String url_ = "${widget.companyData.serverName}Users/ChangePassword";
    Response response =
        await API().post_(context, url_, body_, widget.companyData.userToken);
    if (response.statusCode == 200) {
      dynamic rslt = jsonDecode(response.body);
      dynamic result = rslt["result"];
      if (result == 0) {
        if (mounted)
          ReturnMessages(context).showSnackBar( 'Şifrə dəyişdirildi!', 1);
        if (mounted) Navigator.pop(context);
      } else {
        if (mounted)
          ReturnMessages(context).showSnackBar( 'Köhnə şifrə doğru deyil!', 0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Şifrə dəyişdirilməsi")),
      body: Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 600),
                  decoration: BoxDecoration(
                      color: Colors.white.withAlpha(75),
                      borderRadius: BorderRadius.circular(20)),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        Widgets().getTextFormField(
                            txtOldPassword,
                            (v) {},
                            [LengthLimitingTextInputFormatter(25)],
                            Icons.person,
                            "Könhə şifrə",
                            '*********',
                            false,
                            true),
                        const SizedBox(
                          height: 10,
                        ),
                        Widgets().getTextFormField(
                            txtNewPassword,
                            (v) {},
                            [LengthLimitingTextInputFormatter(25)],
                            Icons.person,
                            "Yeni şifrə",
                            '*********',
                            false,
                            true),
                        const SizedBox(
                          height: 10,
                        ),
                        Widgets().getTextFormField(
                            txtNewControlPassword,
                            (v) {},
                            [LengthLimitingTextInputFormatter(25)],
                            Icons.person,
                            "Yeni şifrə(təkrar)",
                            '*********',
                            false,
                            true),
                        const SizedBox(
                          height: 10,
                        ),
                        Widgets().getElevatedButton('Dəyişdir', () {
                          setState(() {
                            checkPassword();
                          });
                        }, Styles.defaultWidgetForeColor)
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
