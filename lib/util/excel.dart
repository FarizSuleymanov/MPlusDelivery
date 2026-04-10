import 'package:excel/excel.dart';
import 'package:mplusdelivery/util/utils.dart';

import '../model/sharingdata.dart';

class ExcelOperations {
  exportListToExcelFile(String fileName, List headers, List<Fiche> rows) async {
    final excel = Excel.createExcel();
    final sheet = excel.sheets[excel.getDefaultSheet() as String];
    int indexHeader = 0;

    CellStyle cellStyleHeader = CellStyle(
      bold: true,
      bottomBorder: Border(borderStyle: BorderStyle.Thin),
      leftBorder: Border(borderStyle: BorderStyle.Thin),
      rightBorder: Border(borderStyle: BorderStyle.Thin),
      topBorder: Border(borderStyle: BorderStyle.Thin),
    );

    CellStyle cellStyleRow = CellStyle(
      bottomBorder: Border(borderStyle: BorderStyle.Thin),
      leftBorder: Border(borderStyle: BorderStyle.Thin),
      rightBorder: Border(borderStyle: BorderStyle.Thin),
    );

    //  headers.removeAt(headers.length - 1);
    headers.map((header) {
      sheet!.setColumnAutoFit(indexHeader);

      CellIndex cellIndexHeader =
          CellIndex.indexByColumnRow(columnIndex: indexHeader, rowIndex: 0);

      sheet.cell(cellIndexHeader).value = TextCellValue(header['value']);
      sheet.cell(cellIndexHeader).cellStyle = cellStyleHeader;

      for (int j = 0; j < rows.length; j++) {
        Fiche row = rows[j];

        CellIndex cellIndexRow = CellIndex.indexByColumnRow(
            columnIndex: indexHeader, rowIndex: j + 1);

        String rowValue = '';
        switch (header['key']) {
          case 'sharingCode':
            rowValue = row.sharingCode.toString();
            break;
          case 'sharingDate':
            rowValue = row.sharingDate.toString();
            break;
          case 'clientCode':
            rowValue = row.clientCode.toString();
            break;
          case 'clientDescription':
            rowValue = row.clientDescription.toString();
            break;
          case 'ficheSeries':
            rowValue = row.ficheSeries.toString();
            break;
          case 'ficheNumber':
            rowValue = row.ficheNumber.toString();
            break;
          case 'ficheTotal':
            rowValue = row.ficheTotal.toString();
            break;

          case 'ficheWeight':
            rowValue = row.ficheWeight.toString();
            break;
          case 'mikroOrderDate':
            rowValue = row.mikroOrderDate.toString();
            break;
          case 'mikroFicheDate':
            rowValue = row.mikroFicheDate.toString();
            break;
          case 'mikroInvoiceDate':
            rowValue = row.mikroInvoiceDate.toString();
            break;
          case 'status':
            rowValue = Utils().getStatusText(row.status);
            break;
          case 'ficheType':
            rowValue = row.ficheType == 0 ? 'Q' : 'N';
            break;
          case 'complationType':
            rowValue = row.complationType.toString();
            break;
          default:
            rowValue = '';
            break;
        }
        sheet.cell(cellIndexRow).value = TextCellValue(rowValue);
        sheet.cell(cellIndexRow).cellStyle = cellStyleRow;
      }
      indexHeader++;
    }).toList();

    excel.save(
      fileName: 'M+Delivery_$fileName.xlsx',
    );
  }
}
