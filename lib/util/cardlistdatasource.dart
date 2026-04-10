import 'package:syncfusion_flutter_datagrid/datagrid.dart';

class CardListDataSource extends DataGridSource {
  /// Creates the employee data source class with required details.
  CardListDataSource(this.list_, this.gridColums, this.getDataGridRowAdapter) {
    buildDataGridRows();
  }

  void buildDataGridRows() {
    cardList = list_.map<DataGridRow>((l) {
      return DataGridRow(
          cells: gridColums.map<DataGridCell>((column) {
        return DataGridCell(
          columnName: column['key'],
          value: l[column['key']],
        );
      }).toList());
    }).toList();
  }

  late final List list_;
  List gridColums;
  DataGridRowAdapter Function(DataGridRow v) getDataGridRowAdapter;

  List<DataGridRow> cardList = [];

  @override
  List<DataGridRow> get rows => cardList;

  @override
  DataGridRowAdapter buildRow(DataGridRow row) {
    return getDataGridRowAdapter(row);
  }

  refreshDataGrid() {
    notifyListeners();
  }
}
