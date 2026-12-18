import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart';
import '../../dialog/alertdialog.dart';
import '../../model/userparams.dart';
import '../../util/api.dart';
import '../../util/returnmessages.dart';
import '../../util/utils.dart';
import '../../widgets/widgets.dart';

// ignore_for_file: must_be_immutable
class CarStock extends StatefulWidget {
  CarStock(this.companyData, this.reloaded, {super.key});
  final CompanyData companyData;
  bool reloaded;
  @override
  State<CarStock> createState() => _CarStockState();
}

class _CarStockState extends State<CarStock> {
  bool isLoading = true;
  String loadingLabel = 'Yenilənilir...';

  TextEditingController txtWarehouse = TextEditingController();
  List<DropdownMenuItem<String>> cmbDrivers = [], cmbWarehouses = [];
  String selectedDriver = '00000000-0000-0000-0000-000000000000';
  String? selectedWarehouse;
  List<TextEditingController> txtAmount = [];
  List<CarStockData> listCarStock = [];
  List listDrivers = [];

  Future<void> refresh() async {
    setState(() {
      isLoading = true;
    });
    if (selectedWarehouse != null) {
      Map body_ = {
        "carGuid": selectedDriver,
        'warehouse': int.tryParse(selectedWarehouse!) ?? 0
      };
      String url_ = "${widget.companyData.serverName}CarStock/GetCarStocks";
      Response response =
          await API().post_(context, url_, body_, widget.companyData.userToken);
      if (response.statusCode == 200) {
        listCarStock = carStockDataFromJson(response.body);
      }
    }
    setState(() {
      isLoading = false;
    });
  }

  save() async {
    ShowAlertDialog().showYesNoDialog(
        context, 'Xəbərdarlıq', 'Bu sənədi saxlamaq istədiyinizə əminsinizmi?',
        () async {
      setState(() {
        isLoading = true;
        loadingLabel = 'Silinir...';
      });
      List listTransfer = [];
      listCarStock.map((e) {
        if (e.amount > 0) {
          listTransfer
              .add({'itemCode': e.itemCode, 'transferAmount': e.amount});
        }
      }).toList();
      // List listDrivers_ =
      //     listDrivers.where((e) => e['userGuid'] == selectedDriver).toList();
      // dynamic driver_ = listDrivers_[0];
      // int warehouseOut = driver_["userWarehouse"];

      Map body = {
        'transferDetails': listTransfer,
        'warehouseOut': selectedWarehouse,
        'warehouseIn': int.parse(txtWarehouse.text)
      };

      bool result =
          await Utils().saveTransfer(context, widget.companyData, body);
      if (result && mounted) {
        ReturnMessages(context).showSnackBar( 'Sənəd saxlanıldı!', 1);
        refresh();
      } else if (mounted) {
        ReturnMessages(context)
            .showSnackBar( 'Xəta baş verdi. Yenidən yoxlayın!', 0);
      }
      setState(() {
        isLoading = false;
        loadingLabel = 'Yenilənilir...';
      });
    });
  }

  @override
  void initState() {
    txtWarehouse.text = '1';
    fillFields();
    super.initState();
  }

  fillFields() async {
    cmbDrivers.add(DropdownMenuItem(
        value: '00000000-0000-0000-0000-000000000000', child: Text('[Boş]')));
    Map body_ = {"status": "1"};
    String url_ = "${widget.companyData.serverName}Users/GetUsers";
    Response response =
        await API().post_(context, url_, body_, widget.companyData.userToken);
    if (response.statusCode == 200) {
      listDrivers = jsonDecode(response.body) as List;
      listDrivers.map((s) {
        if (s['userRoll'] == 2) {
          cmbDrivers.add(DropdownMenuItem(
              value: s['userGuid'], child: Text(s['userCarNumber'])));
        }
      }).toList();
    }
    setState(() {
      isLoading = false;
    });
  }

  getCarWarehouses(String carGuid) async {
    cmbWarehouses = [];
    Map body_ = {"carGuid": carGuid};
    String url_ = "${widget.companyData.serverName}CarStock/GetCarWareHouses";
    Response response =
        await API().post_(context, url_, body_, widget.companyData.userToken);
    if (response.statusCode == 200) {
      List list_ = jsonDecode(response.body) as List;
      list_.map((s) {
        cmbWarehouses.add(
            DropdownMenuItem(value: s.toString(), child: Text(s.toString())));
      }).toList();
    }
    selectedWarehouse = cmbWarehouses.first.value.toString();
    setState(() {
      isLoading = false;
    });
  }

  getBody() {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height - 250,
      child: !isLoading
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: Container(
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20)),
                    child: FittedBox(
                        child: DataTable(
                            columnSpacing: 10,
                            border: TableBorder.all(
                                width: 1,
                                borderRadius: BorderRadius.circular(20),
                                color: Colors.black.withAlpha(75)),
                            sortColumnIndex: 1,
                            showCheckboxColumn: false,
                            columns: const [
                              DataColumn(
                                  label: Text(
                                "Malın kodu",
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                              )),
                              DataColumn(
                                  label: Text(
                                "Malın adı",
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                              )),
                              DataColumn(
                                  label: Text(
                                "Miqdar",
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                              )),
                              DataColumn(
                                  label: Text(
                                "Qalıq",
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                              )),
                              DataColumn(
                                  label: Text(
                                "Vahid",
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                              )),
                            ],
                            rows: getDataRows()))),
              ),
            )
          : Container(
              height: MediaQuery.sizeOf(context).height - 250,
              child: Center(child: Widgets().setLoading('Yenilənilir...'))),
    );
  }

  List<DataRow> getDataRows() {
    List<DataRow> rows = [];
    int index_ = 0;
    listCarStock.map((data) {
      txtAmount.add(TextEditingController());
      txtAmount[index_].text = data.amount.toString();

      rows.add(DataRow(cells: [
        DataCell(Text(data.itemCode)),
        DataCell(Text(data.itemName)),
        DataCell(Focus(
          onFocusChange: (v) {
            if (!v) {
              setState(() {
                data.amount =
                    data.amount > data.stock ? data.stock : data.amount;
              });
            }
          },
          child: TextFormField(
            controller: txtAmount[index_],
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'(^\d*\.?\d*)'))
            ],
            obscureText: false,
            onChanged: (v) {
              data.amount = v == '' ? 0 : double.parse(v);
            },
          ),
        )),
        DataCell(Text(data.stock.toString())),
        DataCell(Text(data.unit)),
      ]));
      index_++;
    }).toList();
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: refresh,
      child: Scaffold(
        floatingActionButton: FloatingActionButton(
          onPressed: () => save(),
          child: Icon(
            Icons.save,
            color: Colors.white,
            size: 34,
          ),
        ),
        body: Center(
            child: SizedBox(
          height: double.infinity,
          child: SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Container(
                  constraints:
                      const BoxConstraints(maxWidth: 1500, minWidth: 1000),
                  decoration: BoxDecoration(
                      color: Colors.white.withAlpha(125),
                      borderRadius: BorderRadius.circular(20)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Expanded(flex: 10, child: SizedBox()),
                            Expanded(
                                flex: 10,
                                child: Widgets().getDropDownList((v) async {
                                  selectedDriver = v!;
                                  await getCarWarehouses(selectedDriver);
                                  refresh();
                                  setState(() {});
                                }, selectedDriver, cmbDrivers, 'Maşın',
                                    'Maşını seçin', Icons.drive_eta_rounded)),
                            const Expanded(
                              flex: 1,
                              child: SizedBox(),
                            ),
                            Expanded(
                                flex: 10,
                                child: Widgets().getDropDownList((v) {
                                  setState(() {
                                    selectedWarehouse = v!;
                                    refresh();
                                  });
                                },
                                    selectedWarehouse,
                                    cmbWarehouses,
                                    'Maşın anbarı',
                                    'Anbarı seçin',
                                    Icons.warehouse)),
                            const Expanded(
                              flex: 1,
                              child: SizedBox(),
                            ),
                            Expanded(
                              flex: 10,
                              child: Widgets().getTextFormField(
                                  txtWarehouse,
                                  (v) {},
                                  [FilteringTextInputFormatter.digitsOnly],
                                  Icons.warehouse,
                                  'Transfer olunacaq anbar',
                                  'Anbar nömrəsini qeyd edin',
                                  false,
                                  false),
                            ),
                            const Expanded(flex: 10, child: SizedBox()),
                          ],
                        ),
                        const SizedBox(
                          height: 10,
                        ),
                        getBody()
                      ],
                    ),
                  ),
                ),
              )),
        )),
      ),
    );
  }
}

List<CarStockData> carStockDataFromJson(String str) => List<CarStockData>.from(
    json.decode(str).map((x) => CarStockData.fromJson(x)));

String carStockDataToJson(List<CarStockData> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class CarStockData {
  String itemCode;
  String itemName;
  double amount;
  double stock;
  String unit;

  CarStockData({
    required this.itemCode,
    required this.itemName,
    required this.amount,
    required this.stock,
    required this.unit,
  });

  factory CarStockData.fromJson(Map<String, dynamic> json) => CarStockData(
        itemCode: json["itemCode"],
        itemName: json["itemName"],
        amount: json["amount"]?.toDouble(),
        stock: json["stock"]?.toDouble(),
        unit: json["unit"],
      );

  Map<String, dynamic> toJson() => {
        "itemCode": itemCode,
        "itemName": itemName,
        "amount": amount,
        "stock": stock,
        "unit": unit,
      };
}
