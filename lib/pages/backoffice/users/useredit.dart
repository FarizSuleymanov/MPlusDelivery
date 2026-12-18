import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:http/http.dart';
import 'package:mplusdelivery/model/userparams.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import '../../../util/api.dart';
import '../../../util/returnmessages.dart';
import '../../../widgets/widgets.dart';

class UserEdit extends StatefulWidget {
  const UserEdit(this.companyData, this.dataGridRow, {super.key});

  final CompanyData companyData;
  final DataGridRow dataGridRow;

  @override
  State<UserEdit> createState() => _UserEditState();
}

class _UserEditState extends State<UserEdit> {
  bool isLoading = true, isNewCard = true;

  String userGuid = '00000000-0000-0000-0000-000000000000';
  TextEditingController txtName = TextEditingController(),
      txtFullName = TextEditingController(),
      txtCarNumber = TextEditingController(),
      txtPassword = TextEditingController(),
      txtWarehouse = TextEditingController(),
      txtReturnWarehouse = TextEditingController(),
      txtRegionCode = TextEditingController(),
      txtPasswordControl = TextEditingController();

  List<DropdownMenuItem<String>> cmbRoll = [];

  String nullGuid = '00000000-0000-0000-0000-000000000000', selectedRoll = '0';

  fillFields() async {
    cmbRoll.add(const DropdownMenuItem(value: '0', child: Text('Admin')));
    cmbRoll.add(const DropdownMenuItem(value: '1', child: Text('Logistika')));
    cmbRoll.add(const DropdownMenuItem(value: '2', child: Text('Sürücü')));

    List<DataGridCell<dynamic>> cells = widget.dataGridRow.getCells();
    if (cells.isNotEmpty) {
      isNewCard = false;
      cells.map((e) {
        switch (e.columnName) {
          case 'userGuid':
            userGuid = e.value;
            break;
          case 'userName':
            txtName.text = e.value;
            break;
          case 'userFullName':
            txtFullName.text = e.value;
            break;
          case 'userRoll':
            selectedRoll = e.value.toString();
            break;
          case 'userCarNumber':
            txtCarNumber.text = e.value;
            break;
          case 'userWarehouse':
            txtWarehouse.text = e.value.toString();
            break;
          case 'userReturnWarehouse':
            txtReturnWarehouse.text = e.value.toString();
            break;
          case 'userRegionCode':
            txtRegionCode.text = e.value;
            break;
        }
      }).toList();
    }

    setState(() {
      isLoading = false;
    });
  }

  Future<bool> save() async {
    bool result = false;

    String msg = "";

    if (txtName.text == "") {
      msg = "Adı daxil edilməyib!";
    } else if (txtFullName.text == "") {
      msg = "Tam adı daxil edilməyib!";
    } else if (txtCarNumber.text == "" && selectedRoll == '2') {
      msg = "Maşın nömrəsi daxil edilməyib!";
    } else if (txtWarehouse.text == "" && selectedRoll == '2') {
      msg = "Maşın anbarı daxil edilməyib!";
    } else if (txtReturnWarehouse.text == "" && selectedRoll == '2') {
      msg = "Qaytarma anbarı daxil edilməyib!";
    } else if (txtPassword.text == "" && userGuid == nullGuid) {
      msg = "Şifrə daxil edilməyib!";
    } else if (txtPassword.text != txtPasswordControl.text) {
      msg = "Şifrə və təkrar şifrə uyğun deyil!";
    }

    if (msg != "") {
      ReturnMessages(context).showSnackBar( msg, 0);
      return false;
    }
    String pass = "";
    if (txtPassword.text != "") {
      var passBytes = utf8.encode(txtPassword.text);
      var passSha1 = sha1.convert(passBytes);
      pass = passSha1.toString();
    }

    Map body_ = {
      "userGuid": userGuid,
      "createUpdateUserGuid": widget.companyData.userUID,
      "userName": txtName.text,
      "userFullName": txtFullName.text,
      "userRoll": selectedRoll,
      "userPassword": pass,
      "userCarNumber": txtCarNumber.text,
      "userWarehouse": txtWarehouse.text.isEmpty ? 0 : txtWarehouse.text,
      "userReturnWarehouse":
          txtReturnWarehouse.text.isEmpty ? 0 : txtReturnWarehouse.text,
      "userRegionCode": txtRegionCode.text
    };

    String url_ = "${widget.companyData.serverName}Users/InsertUpdateUser";
    Response response =
        await API().post_(context, url_, body_, widget.companyData.userToken);
    if (response.statusCode == 200) {
      if (mounted) {
        ReturnMessages(context)
            .showSnackBar( 'İstifadəçi yadda saxlanıldı', 1);
      }
      result = true;
    }

    return result;
  }

  delete() async {
    if (userGuid != nullGuid) {
      Map body_ = {"userGuid": userGuid};
      String url_ = "${widget.companyData.serverName}Users/DeleteUser";
      Response response =
          await API().post_(context, url_, body_, widget.companyData.userToken);
      if (response.statusCode == 200) {
        if (mounted) {
          ReturnMessages(context).showSnackBar( 'İstifadəçi silindi', 1);
          Navigator.pop(context);
        }
      }
    }
  }

  changeStatus() async {
    if (userGuid != nullGuid) {
      Map body_ = {"userGuid": userGuid};
      String url_ = "${widget.companyData.serverName}Users/ChangeUserStatus";
      Response response =
          await API().post_(context, url_, body_, widget.companyData.userToken);
      if (response.statusCode == 200) {
        if (mounted) {
          ReturnMessages(context)
              .showSnackBar( 'İstifadəçinin vəziyyəti dəyişdirildi', 1);
          Navigator.pop(context);
        }
      }
    }
  }

  List<SpeedDialChild> getSpeedDialChildren() {
    return Widgets().getCardEditOperationMenu(
        context,
        () => save(),
        () => delete(),
        () => changeStatus(),
        () => Navigator.pop(context),
        isNewCard);
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    fillFields();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: const Text('İstifadəçi'),
          automaticallyImplyLeading: false,
        ),
        floatingActionButton: Widgets().setSpeedDial(getSpeedDialChildren()),
        body: Center(
          child: !isLoading
              ? SizedBox(
                  height: double.infinity,
                  child: SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Container(
                            constraints: const BoxConstraints(maxWidth: 700),
                            decoration: BoxDecoration(
                                color: Colors.blueGrey.withAlpha(50),
                                borderRadius: BorderRadius.circular(20)),
                            child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    Widgets().getTextFormField(
                                        txtName,
                                        (v) {},
                                        [
                                          LengthLimitingTextInputFormatter(50),
                                        ],
                                        Icons.account_circle,
                                        'İstifadəçi adı',
                                        'İstifadəçi adını daxil edin',
                                        false,
                                        false),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getTextFormField(
                                        txtFullName,
                                        (v) {},
                                        [
                                          LengthLimitingTextInputFormatter(50),
                                        ],
                                        Icons.account_circle,
                                        'İstifadəçinin tam adı',
                                        'İstifadəçinin tam adını daxil edin',
                                        false,
                                        false),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getDropDownList((v) {
                                      setState(() {
                                        selectedRoll = v!;
                                      });
                                    },
                                        selectedRoll,
                                        cmbRoll,
                                        'Vəzifə',
                                        'Vəzifəsini seçin',
                                        Icons.manage_accounts_rounded),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getTextFormField(
                                        txtCarNumber,
                                        (v) {},
                                        [
                                          LengthLimitingTextInputFormatter(50),
                                        ],
                                        Icons.car_crash,
                                        'Maşın nömrəsi',
                                        'Maşın nömrəsini daxil edin',
                                        false,
                                        false),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getTextFormField(
                                        txtWarehouse,
                                        (v) {},
                                        [
                                          FilteringTextInputFormatter.digitsOnly
                                        ],
                                        Icons.warehouse,
                                        'Maşın anbarı',
                                        'Maşın anbarını daxil edin',
                                        false,
                                        false),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getTextFormField(
                                        txtReturnWarehouse,
                                        (v) {},
                                        [
                                          FilteringTextInputFormatter.digitsOnly
                                        ],
                                        Icons.warehouse,
                                        'Qaytarma anbarı',
                                        'Qaytarma anbarını daxil edin',
                                        false,
                                        false),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getTextFormField(
                                        txtRegionCode,
                                        (v) {},
                                        [LengthLimitingTextInputFormatter(50)],
                                        Icons.code,
                                        'Bölgə kodu',
                                        'Bölgə kodunu daxil edin',
                                        false,
                                        false),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getTextFormField(
                                        txtPassword,
                                        (v) {},
                                        [
                                          LengthLimitingTextInputFormatter(25),
                                        ],
                                        Icons.password,
                                        'Şifrə',
                                        'Şifrəni daxil edin',
                                        false,
                                        true),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getTextFormField(
                                        txtPasswordControl,
                                        (v) {},
                                        [
                                          LengthLimitingTextInputFormatter(25),
                                        ],
                                        Icons.password,
                                        'Şifrə(Təkrar)',
                                        'Şifrəni daxil edin',
                                        false,
                                        true),
                                  ],
                                ))),
                      )),
                )
              : Widgets().setLoading('Yenilənilir...'),
        ));
  }
}
