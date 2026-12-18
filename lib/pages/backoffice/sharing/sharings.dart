import 'dart:convert';
import 'package:date_format/date_format.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:http/http.dart';
import 'package:mplusdelivery/pages/backoffice/sharing/sharingedit.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import '../../../dialog/alertdialog.dart';
import '../../../model/userparams.dart';
import '../../../util/api.dart';
import '../../../util/cardlistdatasource.dart';
import '../../../util/returnmessages.dart';
import '../../../util/utils.dart';
import '../../../widgets/widgets.dart';

// ignore_for_file: must_be_immutable
class Sharings extends StatefulWidget {
  Sharings(this.companyData, this.reloaded, {super.key});
  final CompanyData companyData;
  bool reloaded;

  @override
  State<Sharings> createState() => _SharingsState();
}

class _SharingsState extends State<Sharings> {
  bool reloaded = true, isLoading = true, reloaded_ = true;
  TextEditingController txtDate = TextEditingController();
  String webControllerName = 'Sharings', date_ = '';
  List list = [];
  List gridColumns = [];
  CardListDataSource cardListDataSource = CardListDataSource([], [], (v) {
    return const DataGridRowAdapter(cells: []);
  });

  getData() async {
    Map body_ = {"sharingDate": date_};
    String url_ =
        "${widget.companyData.serverName}$webControllerName/GetSharingHeaders";
    Response response =
        await API().post_(context, url_, body_, widget.companyData.userToken);
    if (response.statusCode == 200) {
      list = jsonDecode(response.body) as List;
    }
    setState(() {
      isLoading = false;
      reloaded = false;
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
                        SharingEdit(widget.companyData, dataGridRow)));
            if (!mounted) return;
            getData();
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
            ? Widgets().getCardListOperationMenuForSharings(() => rowEdit(row),
                () => rowDelete(row), () => rowShowRegistrationDataDialog(row))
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
      List<DataGridCell<dynamic>> listGuid = cells
          .where((element) => element.columnName == "sharingGuid")
          .toList();
      rowGuid = listGuid[0].value;
    }
    return rowGuid;
  }

  rowEdit(DataGridRow row) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => SharingEdit(widget.companyData, row)));
    getData();
  }

  rowDelete(DataGridRow row) async {
    ShowAlertDialog().showYesNoDialog(
        context, 'Xəbərdarlıq', 'Silmək istədiyinizə əminsinizmi?', () async {
      String rowGuid = getGuidFromRow(row);
      if (rowGuid != "") {
        Map body_ = {"sharingGuid": rowGuid};
        String url_ =
            "${widget.companyData.serverName}$webControllerName/DeleteSharingHeader";
        Response response = await API()
            .post_(context, url_, body_, widget.companyData.userToken);
        if (response.statusCode == 200) {
          if (mounted)
            ReturnMessages(context).showSnackBar( 'Bölgü silindi', 1);
        }
      }
      getData();
    });
  }

  rowShowRegistrationDataDialog(DataGridRow row) async {
    String elementGuid = getGuidFromRow(row);
    ShowAlertDialog().showRegistrationDataDialog(
        context, 'Sharings', 'sharing', widget.companyData, elementGuid);
  }

  List<DropdownMenuItem<String>> getDropDownMenuItems(List list) {
    List<DropdownMenuItem<String>> tc = [];
    list.map((item) {
      tc.add(DropdownMenuItem(
          value: item['id'].toString(), child: Text(item['name'].toString())));
    }).toList();
    return tc;
  }

  Future<void> load() async {
    date_ = formatDate(DateTime.now(), [yyyy, mm, dd]);
    txtDate.text = formatDate(DateTime.now(), [dd, '.', mm, '.', yyyy]);
    gridColumns = getColumns();
    await getData();
  }

  setStateWhenReload() {
    if (widget.reloaded) {
      load();
      widget.reloaded = false;
    }
  }

  List getColumns() {
    List columns = [
      {"key": "sharingGuid", "value": "SharingGuid", "visible": false},
      {"key": "sharingCode", "value": "Kodu", "visible": true},
      {"key": "sharingDescription", "value": "Şərh", "visible": true},
      {"key": "sharingDate", "value": "Tarix", "visible": true},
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
                                        color: Colors.white,
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: BorderRadius.all(
                                              Radius.circular(10)),
                                        ),
                                        child: ListTile(
                                            title: Widgets()
                                                .getTextFormFieldForDate(
                                                    txtDate, () async {
                                          await Utils().setDatePickerValue(
                                              txtDate, context);
                                          date_ = Utils()
                                              .getDateFormatForInsert(
                                                  txtDate.text);
                                          getData();
                                        }, 'Tarix')),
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
