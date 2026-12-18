import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:http/http.dart';
import '../../model/userparams.dart';
import '../../util/api.dart';
import '../../util/returnmessages.dart';
import '../../widgets/widgets.dart';

class BackSettings extends StatefulWidget {
  const BackSettings(this.companyData, {super.key});

  final CompanyData companyData;

  @override
  State<BackSettings> createState() => _BackSettingsState();
}

class _BackSettingsState extends State<BackSettings> {
  bool isLoading = true;
  TextEditingController txtMikroDBName = TextEditingController();
  TextEditingController txtGPSAccuracy = TextEditingController();
  TextEditingController txtFTPServer = TextEditingController();
  TextEditingController txtFTPPort = TextEditingController();
  TextEditingController txtFTPUser = TextEditingController();
  TextEditingController txtFTPPassword = TextEditingController();
  TextEditingController txtMikroSeries = TextEditingController();
  bool chkGPSControl = false,
      chkAddImages = false,
      chkMainCLientInInvoice = false;

  fillFields() async {
    String url_ = "${widget.companyData.serverName}Settings/GetParameters";
    Response response =
        await API().post_(context, url_, {}, widget.companyData.userToken);
    if (response.statusCode == 200) {
      List list = jsonDecode(response.body) as List;
      list.map((e) {
        switch (e['name']) {
          case 'MikroDBName':
            txtMikroDBName.text = e['value'];
          case 'MikroSeries':
            txtMikroSeries.text = e['value'];
          case 'GPSAccuracy':
            txtGPSAccuracy.text = e['value'];
          case 'FTPServer':
            txtFTPServer.text = e['value'];
          case 'FTPPort':
            txtFTPPort.text = e['value'];
          case 'FTPUser':
            txtFTPUser.text = e['value'];
          case 'FTPassword':
            txtFTPPassword.text = e['value'];
          case 'GPSControl':
            chkGPSControl = e['value'] == '0' ? false : true;
          case 'AddImages':
            chkAddImages = e['value'] == '0' ? false : true;
          case 'MainClientInInvoice':
            chkMainCLientInInvoice = e['value'] == '0' ? false : true;
        }
      }).toList();
    }
    setState(() {
      isLoading = false;
    });
  }

  Future<bool> save() async {
    Map body_ = {
      "settings": [
        {"name": "MikroDBName", "value": txtMikroDBName.text},
        {"name": "GPSAccuracy", "value": txtGPSAccuracy.text},
        {"name": "FTPServer", "value": txtFTPServer.text},
        {"name": "FTPUser", "value": txtFTPUser.text},
        {
          "name": "FTPPort",
          "value": txtFTPPort.text == '' ? '21' : txtFTPPort.text
        },
        {"name": "FTPassword", "value": txtFTPPassword.text},
        {"name": "MikroSeries", "value": txtMikroSeries.text},
        {"name": "GPSControl", "value": chkGPSControl ? '1' : '0'},
        {"name": "AddImages", "value": chkAddImages ? '1' : '0'},
        {
          "name": "MainClientInInvoice",
          "value": chkMainCLientInInvoice ? '1' : '0'
        },
      ]
    };

    String url_ = "${widget.companyData.serverName}Settings/SetParameters";
    Response response =
        await API().post_(context, url_, body_, widget.companyData.userToken);
    if (response.statusCode == 200) {
      if (mounted) {
        ReturnMessages(context)
            .showSnackBar( 'Nizamlamalar yadda saxlanıldı', 1);
      }
      return true;
    }
    return false;
  }

  List<SpeedDialChild> getSpeedDialChildren() {
    return Widgets().getCardEditOperationMenuForSettings(context, () => save());
  }

  @override
  void initState() {
    super.initState();
    fillFields();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: const Text('Nizamlamalar'),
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
                                        txtMikroDBName,
                                        (v) {},
                                        [
                                          LengthLimitingTextInputFormatter(50),
                                        ],
                                        Icons.data_usage,
                                        'Mikro verilənlər bazası adı',
                                        'Mikro verilənlər bazası adını daxil edin',
                                        false,
                                        false),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getTextFormField(
                                        txtMikroSeries,
                                        (v) {},
                                        [
                                          LengthLimitingTextInputFormatter(6),
                                        ],
                                        Icons.abc,
                                        'Mikro faktura seriyası',
                                        'Mikro faktura seriyasını daxil edin',
                                        false,
                                        false),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getTextFormField(
                                        txtGPSAccuracy,
                                        (v) {},
                                        [
                                          FilteringTextInputFormatter.digitsOnly
                                        ],
                                        Icons.wrong_location_outlined,
                                        'GPS xətası',
                                        'GPS xətasına daxil edin',
                                        false,
                                        false),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getTextFormField(
                                        txtFTPServer,
                                        (v) {},
                                        [
                                          LengthLimitingTextInputFormatter(50),
                                        ],
                                        Icons.http,
                                        'FTP Server',
                                        'FTP Serverini daxil edin',
                                        false,
                                        false),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getTextFormField(
                                        txtFTPPort,
                                        (v) {},
                                        [
                                          FilteringTextInputFormatter.digitsOnly
                                        ],
                                        Icons.lan,
                                        'FTP Port',
                                        'FTP Portunu daxil edin',
                                        false,
                                        false),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getTextFormField(
                                        txtFTPUser,
                                        (v) {},
                                        [
                                          LengthLimitingTextInputFormatter(50),
                                        ],
                                        Icons.manage_accounts,
                                        'FTP istifadəçi adı',
                                        'FTP istifadəçi adını daxil edin',
                                        false,
                                        false),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getTextFormField(
                                        txtFTPPassword,
                                        (v) {},
                                        [
                                          LengthLimitingTextInputFormatter(50),
                                        ],
                                        Icons.password,
                                        'FTP şifrəsi',
                                        'FTP şifrəsini daxil edin',
                                        false,
                                        false),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getCheckedBox(
                                        chkMainCLientInInvoice, (v) {
                                      setState(() {
                                        chkMainCLientInInvoice = v;
                                      });
                                    }, 'Ana cariyə fatkuralansın',
                                        Icons.account_circle_sharp),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getCheckedBox(chkGPSControl, (v) {
                                      setState(() {
                                        chkGPSControl = v;
                                      });
                                    }, 'Ünvanda GPS kontrolu',
                                        Icons.location_on_rounded),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Widgets().getCheckedBox(chkAddImages, (v) {
                                      setState(() {
                                        chkAddImages = v;
                                      });
                                    }, 'Sənəd surətləri əlavə edilsin',
                                        Icons.document_scanner),
                                  ],
                                ))),
                      )),
                )
              : Widgets().setLoading('Yenilənilir...'),
        ));
  }
}
