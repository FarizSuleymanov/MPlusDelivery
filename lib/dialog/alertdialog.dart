import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_session_manager/flutter_session_manager.dart';
import 'package:http/http.dart';
import 'package:mplusdelivery/model/fiche.dart';
import 'package:mplusdelivery/util/returnmessages.dart';
import 'package:mplusdelivery/widgets/widgets.dart';
import '../model/userparams.dart';
import '../theme/styles.dart';
import '../util/api.dart';

class ShowAlertDialog {
  String? selectedCompanyIndex;

  Future<void> showYesNoDialog(BuildContext context, String header,
      String message, VoidCallback onPressedYes) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // user must tap button!
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(header),
          content: SingleChildScrollView(
            child: ListBody(
              children: [
                Text(message),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Bəli'),
              onPressed: () {
                Navigator.of(context).pop();
                onPressedYes();
              },
            ),
            TextButton(
              child: const Text('Xeyr'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> showRegistrationDataDialog(
      BuildContext context,
      String controllerName,
      String methodName,
      CompanyData companyData,
      String elementGuid) async {
    String usrCreate = '', dateCreate = '', usrUpdate = '', dateUpdate = '';

    List registrationDataList = [];
    String url_ =
        "${companyData.serverName}$controllerName/Get${methodName}RegData";
    Map body_ = {'${methodName}Guid': elementGuid};
    Response response =
        await API().post_(context, url_, body_, companyData.userToken);
    if (response.statusCode == 200) {
      registrationDataList = jsonDecode(response.body) as List;
      dynamic registrationData = registrationDataList.elementAtOrNull(0);

      usrCreate = registrationData['createUser'].toString();
      dateCreate = registrationData['createDate'].toString();
      usrUpdate = registrationData['updateUser'].toString();
      dateUpdate = registrationData['updateDate'].toString();
      if (!context.mounted) return;
      return showDialog<void>(
        context: context,
        barrierDismissible: false, // user must tap button!
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Qeyd tarixçəsi'),
            content: SingleChildScrollView(
                child: Row(
              children: [
                Column(
                  children: [
                    const Text(
                      'Əlavə edilmə:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    Text('İstifadəçi: $usrCreate'),
                    const SizedBox(
                      height: 10,
                    ),
                    Text('Tarix:      $dateCreate'),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: SizedBox(height: 80, child: VerticalDivider()),
                ),
                Column(
                  children: [
                    const Text(
                      'Dəyişdirmə:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    Text('İstifadəçi: $usrUpdate'),
                    const SizedBox(
                      height: 10,
                    ),
                    Text('Tarix:      $dateUpdate'),
                  ],
                ),
              ],
            )),
            actions: <Widget>[
              TextButton(
                child: const Text('Oldu'),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
            ],
          );
        },
      );
    }
  }

  Future<void> showFirmSelect(BuildContext context) async {
    UserParams userParams =
        UserParams.fromJson(await SessionManager().get("M+Delivery"));
    selectedCompanyIndex = userParams.selectedCompanyIndex.toString();
    List<DropdownMenuItem<String>> dropDownMenuItemsFirms = [];
    int index = 0;
    userParams.companyDataList.map((e) {
      DropdownMenuItem<String> item = DropdownMenuItem(
          value: index.toString(), child: Text(e.userCompanyName));
      dropDownMenuItemsFirms.add(item);
      index++;
    }).toList();
    if (context.mounted) {
      return showDialog<void>(
        context: context,
        barrierDismissible: false, // user must tap button!
        builder: (BuildContext context) {
          return AlertDialog(
            backgroundColor: Styles.scaffoldBackgroundColorLightMode,
            title: const Text('Firma seçimi'),
            content: Container(
                width: MediaQuery.of(context).size.width / 3,
                decoration: const BoxDecoration(
                  shape: BoxShape.rectangle,
                  borderRadius: BorderRadius.all(Radius.circular(32.0)),
                ),
                child: Widgets().getDropDownList((v) async {
                  userParams.selectedCompanyIndex = int.parse(v!);
                  await SessionManager().set("M+Delivery", userParams);
                  if (context.mounted) {
                    if (userParams
                            .companyDataList[userParams.selectedCompanyIndex]
                            .userRoll ==
                        2) {
                      Navigator.pushNamed(context, "/delivery");
                    } else {
                      Navigator.pushNamed(context, "/backoffice");
                    }
                  }
                }, selectedCompanyIndex, dropDownMenuItemsFirms, 'Firma',
                    'Firma seç', Icons.home_work_rounded)),
            actions: <Widget>[
              TextButton(
                child: const Text('Çıx', style: TextStyle(fontSize: 18)),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
            ],
          );
        },
      );
    } else {
      return;
    }
  }

  Future<void> showInputItemAmountDialog(
      BuildContext context, PointFicheDetail ficheDetail) async {
    TextEditingController txtAmount = TextEditingController();
    txtAmount.text = ficheDetail.deliveredAmount.toString();

    return showDialog<void>(
      context: context,
      barrierDismissible: false, // user must tap button!
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Miqdar daxil et'),
          content: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(2.0),
              child: Column(
                children: [
                  Widgets().getRichText('Adı', ficheDetail.itemName, 0),
                  const SizedBox(
                    height: 10,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Center(
                          child: Widgets()
                              .getRichText('Kodu', ficheDetail.itemCode, 0),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Widgets().getRichText(
                              'Midar', ficheDetail.amount.toString(), 0),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Widgets()
                              .getRichText('Vahidi', ficheDetail.unit, 0),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  TextFormField(
                    onTap: () => txtAmount.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: txtAmount.value.text.length),
                    controller: txtAmount,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(',',
                          replacementString: '.'),
                      FilteringTextInputFormatter.allow(
                          RegExp(r'(^\d*\.?\d{0,4})')),
                    ],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      focusedBorder: const UnderlineInputBorder(
                          borderSide:
                              BorderSide(color: Colors.transparent, width: 0),
                          borderRadius: BorderRadius.all(Radius.circular(10))),
                      enabledBorder: const UnderlineInputBorder(
                          borderSide:
                              BorderSide(color: Colors.transparent, width: 0),
                          borderRadius: BorderRadius.all(Radius.circular(10))),
                      prefixIcon: Icon(
                        Icons.warehouse,
                        color: Styles.defaultWidgetForeColor,
                      ),
                      filled: true,
                      fillColor: Colors.white.withAlpha(200),
                      labelText: 'Miqdar',
                      hintText: 'Miqdar daxil et',
                      labelStyle:
                          TextStyle(color: Styles.defaultWidgetForeColor),
                    ),
                  )
                ],
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Oldu'),
              onPressed: () {
                double deliveredAmount = 0;
                try {
                  deliveredAmount = double.parse(txtAmount.text);
                } catch (e) {
                  deliveredAmount = 0;
                }
                if (deliveredAmount > ficheDetail.amount) {
                  deliveredAmount = ficheDetail.amount;
                  txtAmount.text = deliveredAmount.toString();
                  ReturnMessages(context).showSnackBar(
                      'Sifariş miqdarından artıq daxil edə bilməzsiniz!', 0);
                } else {
                  ficheDetail.deliveredAmount = double.parse(txtAmount.text);
                  Navigator.of(context).pop();
                }
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> removeImageFromList(
      BuildContext context, List<Uint8List> imageList, int index) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // user must tap button!
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Xəbərdarlıq'),
          content: const SingleChildScrollView(
            child: ListBody(
              children: [
                Text('Şəkli silmək istədiyinizə əminsinizmi?'),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Xeyr'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Bəli'),
              onPressed: () {
                imageList.removeAt(index);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}
