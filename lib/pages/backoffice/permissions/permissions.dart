import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart';
import 'package:mplusdelivery/pages/backoffice/permissions/permissionedit.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import '../../../model/userparams.dart';
import '../../../util/api.dart';
import '../../../util/cardlistdatasource.dart';
import '../../../util/utils.dart';
import '../../../widgets/widgets.dart';

// ignore_for_file: must_be_immutable
class Permissions extends StatefulWidget {
  Permissions(this.companyData, this.reloaded, {super.key});
  final CompanyData companyData;
  bool reloaded;
  @override
  State<Permissions> createState() => _PermissionsState();
}

class _PermissionsState extends State<Permissions> {
  bool reloaded = true, isLoading = true, reloaded_ = true;
  String webControllerName = 'Permissions';
  List list = [];
  List gridColumns = [];
  CardListDataSource cardListDataSource = CardListDataSource([], [], (v) {
    return const DataGridRowAdapter(cells: []);
  });

  getData() async {
    String url_ =
        "${widget.companyData.serverName}$webControllerName/GetPermissions";
    Response response =
        await API().post_(context, url_, {}, widget.companyData.userToken);
    if (response.statusCode == 200) {
      list = jsonDecode(response.body) as List;
    }
    setState(() {
      isLoading = false;
      reloaded = false;
    });
  }

  DataGridRowAdapter getDataGridRowAdapter(DataGridRow row) {
    return DataGridRowAdapter(
        cells: row.getCells().map<Widget>((e) {
      return Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8.0),
        child: e.columnName == 'operation'
            ? TextButton(
                onPressed: () => rowEdit(row), child: const Text('Dəyiş'))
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
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => PermissionsEdit(widget.companyData, row)));
    if (!mounted) return;
    getData();
  }

  Future<void> load() async {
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
      {"key": "userGuid", "value": "userGuid", "visible": false},
      {"key": "fullName", "value": "İstifadəçi", "visible": true},
      {"key": "rollNumber", "value": "RollNumber", "visible": false},
      {"key": "rollName", "value": "Tipi", "visible": true},
      {"key": "carNumber", "value": "Maşın nömrəsi", "visible": true},
      {
        "key": "isHaveRouteOrder",
        "value": "Sıradan kənar gediş etmə hüququ",
        "visible": true
      },
      {
        "key": "routeOrderFirstDate",
        "value": "RouteOrderFirstDate",
        "visible": false
      },
      {
        "key": "routeOrderFirstTime",
        "value": "RouteOrderFirstTime",
        "visible": false
      },
      {
        "key": "routeOrderLastDate",
        "value": "RouteOrderLastDate",
        "visible": false
      },
      {
        "key": "routeOrderLastTime",
        "value": "RouteOrderLastTime",
        "visible": false
      },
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
        body: !isLoading
            ? Center(
                child: Padding(
                    padding: const EdgeInsets.all(15.0),
                    child: Container(
                        height: double.infinity,
                        constraints: const BoxConstraints(
                            maxWidth: 1500, minWidth: 1000),
                        decoration: BoxDecoration(
                            color: Colors.white.withAlpha(125),
                            borderRadius: BorderRadius.circular(20)),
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
                                columns: Utils().getGridColumns(gridColumns),
                                headerGridLinesVisibility:
                                    GridLinesVisibility.both,
                                gridLinesVisibility: GridLinesVisibility.both,
                              ),
                            ),
                          ),
                        ))),
              )
            : Center(
                child: Widgets().setLoading('Yenilənilir...'),
              ),
      ),
    );
  }
}
