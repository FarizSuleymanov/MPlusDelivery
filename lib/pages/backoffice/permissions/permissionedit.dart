import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import '../../../model/userparams.dart';
import '../../../util/api.dart';
import '../../../util/returnmessages.dart';
import '../../../util/utils.dart';
import '../../../widgets/widgets.dart';

class PermissionsEdit extends StatefulWidget {
  const PermissionsEdit(this.companyData, this.dataGridRow, {super.key});

  final CompanyData companyData;
  final DataGridRow dataGridRow;

  @override
  State<PermissionsEdit> createState() => _PermissionsEditState();
}

class _PermissionsEditState extends State<PermissionsEdit> {
  bool isLoading = true, isNewCard = true;

  String userGuid = '00000000-0000-0000-0000-000000000000';
  TextEditingController txtRouteOrderDateFirst = TextEditingController(),
      txtRouteOrderDateLast = TextEditingController(),
      txtRouteOrderTimeFirst = TextEditingController(),
      txtRouteOrderTimeLast = TextEditingController();
  String userFullName = '';

  fillFields() async {
    List<DataGridCell<dynamic>> cells = widget.dataGridRow.getCells();
    if (cells.isNotEmpty) {
      isNewCard = false;
      cells.map((e) {
        switch (e.columnName) {
          case 'userGuid':
            userGuid = e.value;
            break;
          case 'fullName':
            userFullName = e.value.toString();
            break;
          case 'routeOrderFirstDate':
            txtRouteOrderDateFirst.text = e.value.toString();
            break;
          case 'routeOrderFirstTime':
            txtRouteOrderTimeFirst.text = e.value.toString();
            break;
          case 'routeOrderLastDate':
            txtRouteOrderDateLast.text = e.value.toString();
            break;
          case 'routeOrderLastTime':
            txtRouteOrderTimeLast.text = e.value.toString();
            break;
        }
      }).toList();
    }
    setState(() {
      isLoading = false;
    });
  }

  save() async {
    String dateFirst =
        Utils().getDateFormatForInsert(txtRouteOrderDateFirst.text) +
            ' ' +
            txtRouteOrderTimeFirst.text;
    String dateLast =
        Utils().getDateFormatForInsert(txtRouteOrderDateLast.text) +
            ' ' +
            txtRouteOrderTimeLast.text;

    Map body_ = {
      "userGuid": userGuid,
      "permissions": [
        {"name": "RouteOrderFirstDate", "value": dateFirst, "status": false},
        {"name": "RouteOrderLastDate", "value": dateLast, "status": false}
      ]
    };
    String url_ = "${widget.companyData.serverName}Permissions/SetPermissions";
    Response response =
        await API().post_(context, url_, body_, widget.companyData.userToken);
    if (response.statusCode == 200) {
      if (mounted) {
        Navigator.pop(context);
        ReturnMessages(context)
            .showSnackBar( 'İstifadəçi yadda saxlanıldı', 1);
      }
    }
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
          title: Text('İstifadəçi: $userFullName'),
          automaticallyImplyLeading: false,
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => save(),
          backgroundColor: Colors.green,
          child: const Icon(
            Icons.save,
            color: Colors.white,
          ),
        ),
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
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Text(
                                      'Rota dəyişdirə bilmə hüququ',
                                      style: TextStyle(fontSize: 18),
                                    ),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Widgets()
                                              .getTextFormFieldForDate(
                                                  txtRouteOrderDateFirst,
                                                  () async {
                                            await Utils().setDatePickerValue(
                                                txtRouteOrderDateFirst,
                                                context);
                                          }, 'Başlanğıc tarixi'),
                                        ),
                                        const SizedBox(
                                          width: 10,
                                        ),
                                        Expanded(
                                          child: Widgets()
                                              .getTextFormFieldForDate(
                                                  txtRouteOrderTimeFirst,
                                                  () async {
                                            await Utils().setTimePickerValue(
                                                txtRouteOrderTimeFirst,
                                                context);
                                          }, 'Başlanğıc saatı'),
                                        )
                                      ],
                                    ),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Widgets()
                                              .getTextFormFieldForDate(
                                                  txtRouteOrderDateLast,
                                                  () async {
                                            await Utils().setDatePickerValue(
                                                txtRouteOrderDateLast, context);
                                          }, 'Bitiş tarixi'),
                                        ),
                                        const SizedBox(
                                          width: 10,
                                        ),
                                        Expanded(
                                          child: Widgets()
                                              .getTextFormFieldForDate(
                                                  txtRouteOrderTimeLast,
                                                  () async {
                                            await Utils().setTimePickerValue(
                                                txtRouteOrderTimeLast, context);
                                          }, 'Bitiş saatı'),
                                        )
                                      ],
                                    )
                                  ],
                                ))),
                      )),
                )
              : Widgets().setLoading('Yenilənilir...'),
        ));
  }
}
