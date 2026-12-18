import 'package:date_format/date_format.dart';
import 'package:file_saver/file_saver.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:http/http.dart';
import '../../model/sharingdata.dart';
import '../../model/userparams.dart';
import '../../theme/styles.dart';
import '../../util/api.dart';
import '../../util/excel.dart';
import '../../util/utils.dart';
import '../../widgets/widgets.dart';

// ignore_for_file: must_be_immutable
class Report extends StatefulWidget {
  Report(this.companyData, this.reloaded, {super.key});
  final CompanyData companyData;
  bool reloaded;
  @override
  State<Report> createState() => _ReportState();
}

class _ReportState extends State<Report> {
  bool isLoading = false;
  TextEditingController txtCode = TextEditingController(),
      txtDateFirst = TextEditingController(),
      txtDateLast = TextEditingController(),
      txtSearch = TextEditingController();

  String _searchResult = '', nullGuid = '00000000-0000-0000-0000-000000000000';

  List<Car> listCars = [];
  int selectedCar = 0;
  List<Fiche> listSelectedFichesByCar = [];
  List gridHeaders = [];

  downloadImages(Fiche fiche) async {
    String url_ =
        "${widget.companyData.serverName}Fiche/GetFicheImage?fileName=";
    for (int i = 0; i < 10; i++) {
      String imageName = fiche.ficheSeries +
          '_' +
          fiche.ficheNumber.toString() +
          '_' +
          i.toString() +
          '.jpg';
      Response response =
          await API().getImage_(url_ + imageName, widget.companyData.userToken);
      if (response.statusCode == 200 && response.contentLength != 0) {
        FileSaver.instance.saveFile(name: imageName, bytes: response.bodyBytes);
      } else {
        return;
      }
    }
  }

  carItemsSelected(int carIndex) {
    setState(() {
      selectedCar = carIndex;
      listSelectedFichesByCar = listCars[selectedCar].carFiches;
      _searchResult = "";
      txtSearch.clear();
    });
  }

  Future<void> refresh() async {
    setState(() {
      isLoading = true;
    });
    _searchResult = '';
    listCars = [];
    listSelectedFichesByCar = [];
    selectedCar = 0;
    String firstDate = Utils().getDateFormatForInsert(txtDateFirst.text);
    String lastDate = Utils().getDateFormatForInsert(txtDateLast.text);
    Map body_ = {
      "sharingHeaderGuid": nullGuid,
      "firstDate": firstDate,
      "lastDate": lastDate,
      "sharingCode": txtCode.text
    };
    String url_ = "${widget.companyData.serverName}Sharings/GetSharingLines";
    if (mounted) {
      Response response =
          await API().post_(context, url_, body_, widget.companyData.userToken);
      if (response.statusCode == 200) {
        listCars = carFromJson(response.body);
      }
    }
    setState(() {
      isLoading = false;
    });
  }

  Widget widgetCarDragItem(Car car) {
    return DragTarget<List<Fiche>>(
      builder: (context, candidateItems, rejectedItems) {
        return widgetCarItem(car);
      },
      onAcceptWithDetails: (details) {
        setState(() {
          details.data.map((e) {
            e.checked = false;
            car.carFiches.add(e);
            listCars[selectedCar].carFiches.remove(e);
            listSelectedFichesByCar.remove(e);
          }).toList();
        });
      },
    );
  }

  Widget widgetCarItem(Car car) {
    int index = listCars.indexOf(car);
    return TextButton(
      onPressed: () => carItemsSelected(index),
      child: Container(
        decoration: BoxDecoration(
            color: car.carFiches.isNotEmpty
                ? Styles.defaultSelectedCar
                : Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: index == selectedCar ? Border.all() : null),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              const Expanded(flex: 1, child: Icon(Icons.directions_car_sharp)),
              Expanded(
                  flex: 5,
                  child: Column(
                    children: [
                      Text(
                        car.carNumber,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black),
                      ),
                      Text(
                        car.carDriver,
                        style:
                            const TextStyle(fontSize: 16, color: Colors.black),
                      ),
                      Text(
                        'Yüklənən kütlə: ${car.carWeight}',
                        style: const TextStyle(color: Colors.black),
                      )
                    ],
                  ))
            ],
          ),
        ),
      ),
    );
  }

  Widget widgetSearchCard() {
    return Card(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
        //set border radius more than 50% of height and width to make circle
      ),
      child: ListTile(
        leading: const Icon(Icons.search),
        title: TextField(
            controller: txtSearch,
            decoration: const InputDecoration(
                hintText: 'Axtarış', border: InputBorder.none),
            onChanged: (value) {
              setState(() {
                _searchResult = value;
                _searchResult = _searchResult.toLowerCase();
                listSelectedFichesByCar = listCars[selectedCar]
                    .carFiches
                    .where((fiche) =>
                        fiche.clientCode
                            .toLowerCase()
                            .contains(_searchResult) ||
                        fiche.clientDescription
                            .toLowerCase()
                            .contains(_searchResult))
                    .toList();
              });
            }),
        trailing: IconButton(
          icon: const Icon(Icons.cancel),
          onPressed: () {
            setState(() {
              txtSearch.clear();
              _searchResult = '';
              listSelectedFichesByCar = listCars[selectedCar].carFiches;
            });
          },
        ),
      ),
    );
  }

  Widget widgetCarList() {
    return Container(
      width: 320,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          color: Colors.blueGrey.withAlpha(50)),
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: ListView.builder(
            scrollDirection: Axis.vertical,
            itemCount: listCars.length,
            itemBuilder: (BuildContext context, int index) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
                child: widgetCarDragItem(listCars[index]),
              );
            }),
      ),
    );
  }

  Widget widgetFicheList() {
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            color: Colors.blueGrey.withAlpha(50)),
        child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: Container(
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20)),
                    child: FittedBox(
                        child: DataTable(
                      sortColumnIndex: 1,
                      columns: gridHeaders
                          .map(
                            (e) => DataColumn(
                                label: Text(
                              e['value'],
                            )),
                          )
                          .toList(),
                      rows: listSelectedFichesByCar
                          .map((data) => DataRow(
                                  color:
                                      WidgetStateProperty.resolveWith<Color?>(
                                          (Set<WidgetState> states) {
                                    return Styles()
                                        .getCarLineStatusColor(data.status);
                                  }),
                                  cells: [
                                    DataCell(Text(
                                      data.sharingCode.toString(),
                                      style: getRowTextStyle(data.ficheType,data.status
                                      ),
                                    )),
                                    DataCell(Text(data.sharingDate.toString(),
                                        style:
                                            getRowTextStyle(data.ficheType,data.status))),
                                    DataCell(Text(data.clientCode.toString(),
                                        style:
                                            getRowTextStyle(data.ficheType,data.status))),
                                    DataCell(Text(
                                        data.clientDescription.toString(),
                                        style:
                                            getRowTextStyle(data.ficheType,data.status))),
                                    DataCell(Text(
                                        data.ficheType == 0 ? 'Q' : 'N',
                                        style:
                                            getRowTextStyle(data.ficheType,data.status))),
                                    DataCell(Text(data.ficheSeries.toString(),
                                        style:
                                            getRowTextStyle(data.ficheType,data.status))),
                                    DataCell(Text(data.ficheNumber.toString(),
                                        style:
                                            getRowTextStyle(data.ficheType,data.status))),
                                    DataCell(Text(data.ficheTotal.toString(),
                                        style:
                                            getRowTextStyle(data.ficheType,data.status))),
                                    DataCell(Text(data.ficheWeight.toString(),
                                        style:
                                            getRowTextStyle(data.ficheType,data.status))),
                                    DataCell(Text(
                                        data.complationType.toString(),
                                        style:
                                            getRowTextStyle(data.ficheType,data.status))),
                                    DataCell(Text(
                                        data.mikroOrderDate.toString(),
                                        style:
                                            getRowTextStyle(data.ficheType,data.status))),
                                    DataCell(Text(
                                        data.mikroFicheDate.toString(),
                                        style:
                                            getRowTextStyle(data.ficheType,data.status))),
                                    DataCell(Text(
                                        data.mikroInvoiceDate.toString(),
                                        style:
                                            getRowTextStyle(data.ficheType,data.status))),
                                    DataCell(Text(
                                        Utils().getStatusText(data.status),
                                        style:
                                            getRowTextStyle(data.ficheType,data.status))),
                                    DataCell(data.status == 3
                                        ? IconButton(
                                            onPressed: () =>
                                                downloadImages(data),
                                            icon: Icon(
                                              Icons.download,
                                              color: Colors.blue,
                                            ),
                                            tooltip: 'Şəkilləri yüklə',
                                          )
                                        : Container()),
                                  ]))
                          .toList(), // converting at last into list.
                    )),
                  )),
            )),
      ),
    );
  }

  Widget getBody() {
    return Container(
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(maxWidth: 1600),
      decoration: BoxDecoration(
          color: Colors.white.withAlpha(125),
          borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height - 290,
        width: double.maxFinite,
        child: Padding(
            padding: const EdgeInsets.all(2),
            child: Row(
              children: [
                widgetCarList(),
                const SizedBox(
                  width: 5,
                ),
                Expanded(child: widgetFicheList())
              ],
            )),
      ),
    );
  }

  Widget getInfoItem(String header, String value) {
    return Expanded(
        child: Container(
      decoration: BoxDecoration(
          color: Colors.white.withAlpha(125),
          borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Center(
          child: Widgets().getRichText(header, value, 0),
        ),
      ),
    ));
  }

  List<SpeedDialChild> getSpeedDialChildren() {
    return [
      SpeedDialChild(
          child: const Icon(Icons.refresh),
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          label: 'Yenilə',
          onTap: () => refresh()),
      SpeedDialChild(
          child: const Icon(Icons.table_chart),
          backgroundColor: Colors.deepOrange,
          foregroundColor: Colors.white,
          label: 'Excel-ə köçür',
          onTap: () {
            ExcelOperations().exportListToExcelFile(
                'Report', gridHeaders, listSelectedFichesByCar);
          }),
    ];
  }

  getRowTextStyle(int invoiceType,int status) {
    Color color = Colors.black;
    if (invoiceType == 0 && status!=4) {
      color = Colors.red;
    }
    TextStyle rowTextStyle = TextStyle(color: color);
    return rowTextStyle;
  }

  @override
  void initState() {
    _searchResult = '';
    txtDateFirst.text = formatDate(DateTime.now(), [dd, '.', mm, '.', yyyy]);
    txtDateLast.text = formatDate(DateTime.now(), [dd, '.', mm, '.', yyyy]);
    super.initState();
    gridHeaders = [
      {'key': 'sharingCode', 'value': 'Bölgü kodu'},
      {'key': 'sharingDate', 'value': 'Bölgü tarixi'},
      {'key': 'clientCode', 'value': 'Müştəri kodu'},
      {'key': 'clientDescription', 'value': 'Müştəri adı'},
      {'key': 'ficheType', 'value': 'Tipi'},
      {'key': 'ficheSeries', 'value': 'Seriya'},
      {'key': 'ficheNumber', 'value': 'Sıra'},
      {'key': 'ficheTotal', 'value': 'Net'},
      {'key': 'ficheWeight', 'value': 'Ağırlıq'},
      {'key': 'complationType', 'value': 'Tamamlanma'},
      {'key': 'mikroOrderDate', 'value': 'Sifariş tarixi'},
      {'key': 'mikroFicheDate', 'value': 'Qaimə tarixi'},
      {'key': 'mikroInvoiceDate', 'value': 'Faktura tarixi'},
      {'key': 'status', 'value': 'Vəziyyəti'},
      {'key': 'picture', 'value': 'Şəkillər'},
    ];
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: refresh,
      child: Scaffold(
        floatingActionButton: FloatingActionButton(
            child: Icon(
              Icons.table_chart,
              color: Colors.white,
            ),
            onPressed: () => ExcelOperations().exportListToExcelFile(
                'Report', gridHeaders, listSelectedFichesByCar)),
        body: Center(
          child: !isLoading
              ? SizedBox(
                  height: double.infinity,
                  child: SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Container(
                          constraints: const BoxConstraints(
                              maxWidth: 1500, minWidth: 1000),
                          decoration: BoxDecoration(
                              color: Colors.white.withAlpha(125),
                              borderRadius: BorderRadius.circular(20)),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                        flex: 10,
                                        child: Widgets().getTextFormField(
                                            txtCode,
                                            (v) {},
                                            [
                                              LengthLimitingTextInputFormatter(
                                                  25),
                                            ],
                                            Icons.code,
                                            'Kod üzrə',
                                            'Kodu daxil edin',
                                            false,
                                            false)),
                                    const Expanded(
                                      flex: 1,
                                      child: SizedBox(),
                                    ),
                                    Expanded(
                                        flex: 8,
                                        child: Widgets()
                                            .getTextFormFieldForDate(
                                                txtDateFirst, () async {
                                          await Utils().setDatePickerValue(
                                              txtDateFirst, context);
                                        }, 'İlk tarix')),
                                    const Expanded(flex: 1, child: SizedBox()),
                                    Expanded(
                                        flex: 8,
                                        child: Widgets()
                                            .getTextFormFieldForDate(
                                                txtDateLast, () async {
                                          await Utils().setDatePickerValue(
                                              txtDateLast, context);
                                        }, 'Son tarix')),
                                    const Expanded(flex: 1, child: SizedBox()),
                                    Expanded(
                                        flex: 6,
                                        child: Widgets().getElevatedButton(
                                            'Yenilə',
                                            () => refresh(),
                                            Styles.defaultWidgetForeColor)),
                                    const Expanded(flex: 2, child: SizedBox()),
                                    Expanded(
                                        flex: 20, child: widgetSearchCard()),
                                  ],
                                ),
                                const SizedBox(
                                  height: 5,
                                ),
                                Row(
                                  children: [
                                    getInfoItem(
                                        'Ümumi',
                                        listSelectedFichesByCar.length
                                            .toString()),
                                    SizedBox(
                                      width: 10,
                                    ),
                                    getInfoItem(
                                        'Gözləmədə',
                                        listSelectedFichesByCar
                                            .where((e) => e.status == 0)
                                            .toList()
                                            .length
                                            .toString()),
                                    SizedBox(
                                      width: 10,
                                    ),
                                    getInfoItem(
                                        'Yolda',
                                        listSelectedFichesByCar
                                            .where((e) => e.status == 1)
                                            .toList()
                                            .length
                                            .toString()),
                                    SizedBox(
                                      width: 10,
                                    ),
                                    getInfoItem(
                                        'Ünvanda',
                                        listSelectedFichesByCar
                                            .where((e) => e.status == 2)
                                            .toList()
                                            .length
                                            .toString()),
                                    SizedBox(
                                      width: 10,
                                    ),
                                    getInfoItem(
                                        'Çatdırılıb',
                                        listSelectedFichesByCar
                                            .where((e) => e.status == 3)
                                            .toList()
                                            .length
                                            .toString()),
                                    SizedBox(
                                      width: 10,
                                    ),
                                    getInfoItem(
                                        'Silinib',
                                        listSelectedFichesByCar
                                            .where((e) => e.status == 4)
                                            .toList()
                                            .length
                                            .toString()),
                                    SizedBox(
                                      width: 10,
                                    ),
                                    getInfoItem(
                                        'Ötürülüb',
                                        listSelectedFichesByCar
                                            .where((e) => e.status == 5)
                                            .toList()
                                            .length
                                            .toString()),
                                  ],
                                ),
                                const SizedBox(
                                  height: 5,
                                ),
                                getBody(),
                              ],
                            ),
                          ),
                        ),
                      )),
                )
              : Widgets().setLoading('Yenilənilir...'),
        ),
      ),
    );
  }
}
