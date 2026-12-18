import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:http/http.dart';
import 'package:mplusdelivery/dialog/alertdialog.dart';
import 'package:mplusdelivery/model/userparams.dart';
import 'package:mplusdelivery/pages/backoffice/users/useredit.dart';
import 'package:mplusdelivery/util/api.dart';
import 'package:mplusdelivery/util/returnmessages.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import '../../../util/cardlistdatasource.dart';
import '../../../util/utils.dart';
import '../../../widgets/widgets.dart';

// ignore_for_file: must_be_immutable
class Users extends StatefulWidget {
  Users(this.companyData, this.reloaded, {super.key});

  final CompanyData companyData;
  bool reloaded;

  @override
  State<Users> createState() => _UsersState();
}

class _UsersState extends State<Users> {
  bool reloaded = true, isLoading = true, reloaded_ = true;

  List<DropdownMenuItem<String>> dropDownMenuItemsStatus = [];
  var selectedStatusID = '1';
  String webControllerName = 'Users';
  List list = [];
  List gridColumns = [];
  CardListDataSource cardListDataSource = CardListDataSource([], [], (v) {
    return const DataGridRowAdapter(cells: []);
  });

  getData(dynamic selectedStatusID_) async {
    Map body_ = {"status": selectedStatusID_};
    String url_ = "${widget.companyData.serverName}$webControllerName/GetUsers";
    Response response =
        await API().post_(context, url_, body_, widget.companyData.userToken);
    if (response.statusCode == 200) {
      list = jsonDecode(response.body) as List;
    }
    setState(() {
      isLoading = false;
      reloaded = false;
      selectedStatusID = selectedStatusID_;
    });
  }

  List<SpeedDialChild> getSpeedDialChildren() {
    return [
      SpeedDialChild(
          child: const Icon(Icons.add),
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          label: 'Əlavə et',
          onTap: () async {
            DataGridRow dataGridRow = const DataGridRow(cells: []);
            await Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) =>
                        UserEdit(widget.companyData, dataGridRow)));
            if (!mounted) return;
            getData(selectedStatusID);
          }),
    ];
  }

  DataGridRowAdapter getDataGridRowAdapter(DataGridRow row) {
    return DataGridRowAdapter(
        cells: row.getCells().map<Widget>((e) {
      return Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8.0),
        child: e.columnName == 'operation'
            ? Widgets().getCardListOperationMenu(
                () => rowEdit(row),
                () => rowDelete(row),
                () => rowChangeStatus(row),
                () => rowShowRegistrationDataDialog(row),
                selectedStatusID)
            : Text(e.value
                .toString()
                .replaceAll('true', 'Bəli')
                .replaceAll('false', 'Xeyr')),
      );
    }).toList());
  }

  String getGuidFromRow(DataGridRow row) {
    List<DataGridCell<dynamic>> cells = row.getCells();
    String rowGuid = "";
    if (cells.isNotEmpty) {
      List<DataGridCell<dynamic>> listGuid =
          cells.where((element) => element.columnName == "userGuid").toList();
      rowGuid = listGuid[0].value;
    }
    return rowGuid;
  }

  rowEdit(DataGridRow row) async {
    if (selectedStatusID == '1') {
      await Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => UserEdit(widget.companyData, row)));
      if (!mounted) return;
      getData(selectedStatusID);
    } else {
      ReturnMessages(context)
          .showSnackBar( 'Əvvəlcə kartı aktiv etməlisiniz!', 0);
    }
  }

  rowDelete(DataGridRow row) async {
    String rowGuid = getGuidFromRow(row);
    if (rowGuid != "") {
      Map body_ = {"userGuid": rowGuid};
      String url_ =
          "${widget.companyData.serverName}$webControllerName/DeleteUser";
      Response response =
          await API().post_(context, url_, body_, widget.companyData.userToken);
      if (response.statusCode == 200) {
        if (mounted)
          ReturnMessages(context).showSnackBar( 'İstifadəçi silindi', 1);
      }
    }
    getData(selectedStatusID);
  }

  rowChangeStatus(DataGridRow row) async {
    String rowGuid = getGuidFromRow(row);
    if (rowGuid != "") {
      Map body_ = {
        "userGuid": rowGuid,
        "userStatus": selectedStatusID == '0' ? 1 : 0
      };
      String url_ =
          "${widget.companyData.serverName}$webControllerName/ChangeUserStatus";
      Response response =
          await API().post_(context, url_, body_, widget.companyData.userToken);
      if (response.statusCode == 200) {
        if (mounted)
          ReturnMessages(context)
              .showSnackBar( 'İstifadəçinin vəziyyəti dəyişdirildi', 1);
      }
    }
    getData(selectedStatusID);
  }

  rowShowRegistrationDataDialog(DataGridRow row) async {
    String elementGuid = getGuidFromRow(row);
    ShowAlertDialog().showRegistrationDataDialog(
        context, 'Users', 'user', widget.companyData, elementGuid);
  }

  List<DropdownMenuItem<String>> getDropDownMenuItems(List list) {
    List<DropdownMenuItem<String>> tc = [];
    list.map((item) {
      tc.add(DropdownMenuItem(
          value: item['id'].toString(), child: Text(item['name'].toString())));
    }).toList();
    return tc;
  }

  List<DropdownMenuItem<String>> getStatusList() {
    List listTypes = [
      {'id': '1', 'name': 'Aktiv'},
      {'id': '0', 'name': 'Passiv'}
    ];
    return getDropDownMenuItems(listTypes);
  }

  Future<void> load() async {
    dropDownMenuItemsStatus = getStatusList();
    gridColumns = getColumns();
    await getData(selectedStatusID);
  }

  setStateWhenReload() {
    if (widget.reloaded) {
      load();
      widget.reloaded = false;
    }
  }

  List getColumns() {
    List columns = [
      {"key": "userGuid", "value": "userGuid", "visible": false},
      {"key": "userName", "value": "İstifadəçi adı", "visible": true},
      {
        "key": "userFullName",
        "value": "İstifadəçinin tam adı",
        "visible": true
      },
      {"key": "userRoll", "value": "Əməliyyat", "visible": false},
      {"key": "userRollName", "value": "Vəzifə", "visible": true},
      {"key": "userCarNumber", "value": "Maşın nömrəsi", "visible": true},
      {"key": "userWarehouse", "value": "Maşın anbarı", "visible": true},
      {
        "key": "userReturnWarehouse",
        "value": "Qaytarma anbarı",
        "visible": true
      },
      {"key": "userRegionCode", "value": "Bölgə kodu", "visible": false},
      {"key": "operation", "value": "Əməliyyat", "visible": true},
    ];

    return columns;
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  Widget build(BuildContext context) {
    setStateWhenReload();
    cardListDataSource =
        CardListDataSource(list, gridColumns, (v) => getDataGridRowAdapter(v));
    return RefreshIndicator(
      onRefresh: load,
      child: Scaffold(
        floatingActionButton: Widgets().setSpeedDial(getSpeedDialChildren()),
        body: !isLoading
            ? Center(
                child: Padding(
                    padding: const EdgeInsets.all(15.0),
                    child: Container(
                        constraints: const BoxConstraints(
                            maxWidth: 1500, minWidth: 1000),
                        decoration: BoxDecoration(
                            color: Colors.white.withAlpha(125),
                            borderRadius: BorderRadius.circular(20)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(50, 10, 10, 0),
                                  child: Container(
                                      constraints: const BoxConstraints(
                                          maxWidth: 400, minWidth: 200),
                                      child: Card(
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: BorderRadius.all(
                                              Radius.circular(10)),
                                        ),
                                        child: ListTile(
                                          leading: const Icon(Icons.comment),
                                          title: DropdownButtonFormField(
                                            decoration: const InputDecoration(
                                              focusedBorder:
                                                  UnderlineInputBorder(
                                                      borderSide: BorderSide(
                                                          color: Colors
                                                              .transparent,
                                                          width: 0),
                                                      borderRadius:
                                                          BorderRadius.all(
                                                              Radius.circular(
                                                                  10))),
                                              enabledBorder:
                                                  UnderlineInputBorder(
                                                      borderSide: BorderSide(
                                                          color: Colors
                                                              .transparent,
                                                          width: 0),
                                                      borderRadius:
                                                          BorderRadius.all(
                                                              Radius.circular(
                                                                  10))),
                                              filled: true,
                                              fillColor: Color(0xFFf2f6fb),
                                            ),
                                            items: getStatusList(),
                                            onChanged: (newVal) {
                                              getData(newVal);
                                            },
                                            initialValue: selectedStatusID,
                                            style:
                                                const TextStyle(fontSize: 18),
                                          ),
                                        ),
                                      )),
                                ),
                              ],
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(15)),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(18.0),
                                    child: SfDataGrid(
                                      footerFrozenColumnsCount: 1,
                                      shrinkWrapRows: true,
                                      source: cardListDataSource,
                                      columnWidthMode: ColumnWidthMode.fill,
                                      allowSorting: true,
                                      headerRowHeight: 65,
                                      showVerticalScrollbar: true,
                                      showHorizontalScrollbar: true,
                                      showColumnHeaderIconOnHover: true,
                                      columns:
                                          Utils().getGridColumns(gridColumns),
                                      headerGridLinesVisibility:
                                          GridLinesVisibility.both,
                                      gridLinesVisibility:
                                          GridLinesVisibility.both,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ))),
              )
            : Center(
                child: Widgets().setLoading('Yenilənilir...'),
              ),
      ),
    );
  }
}
