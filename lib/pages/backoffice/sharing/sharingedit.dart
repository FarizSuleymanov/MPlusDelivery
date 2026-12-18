import 'dart:convert';
import 'package:date_format/date_format.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart';
import 'package:mplusdelivery/model/sharingdata.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import '../../../dialog/alertdialog.dart';
import '../../../model/userparams.dart';
import '../../../theme/styles.dart';
import '../../../util/api.dart';
import '../../../util/returnmessages.dart';
import '../../../util/utils.dart';
import '../../../widgets/widgets.dart';

class SharingEdit extends StatefulWidget {
  const SharingEdit(this.companyData, this.dataGridRow, {super.key});

  final CompanyData companyData;
  final DataGridRow dataGridRow;

  @override
  State<SharingEdit> createState() => _SharingEditState();
}

class _SharingEditState extends State<SharingEdit> {
  bool isLoading = true,
      isNewCard = true,
      isFichesLoading = false,
      isSelectedAll = false;

  String sharingGuid = '00000000-0000-0000-0000-000000000000',
      _searchResult = '';

  TextEditingController txtCode = TextEditingController(),
      txtDescription = TextEditingController(),
      txtDate = TextEditingController(),
      txtDateFirst = TextEditingController(),
      txtDateLast = TextEditingController(),
      txtSearch = TextEditingController();

  String nullGuid = '00000000-0000-0000-0000-000000000000';
  List<Car> listCars = [];
  int selectedCar = 0;
  List<Fiche> listSelectedFichesByCar = [];

  final GlobalKey _draggableKey = GlobalKey();

  fillFields() async {
    _searchResult = '';
    txtDateFirst.text = formatDate(DateTime.now(), [dd, '.', mm, '.', yyyy]);
    txtDateLast.text = formatDate(DateTime.now(), [dd, '.', mm, '.', yyyy]);

    Car emptyCar = Car(
        carGuid: nullGuid,
        carDriver: 'Bölüşdürülməmiş qaimələr',
        carNumber: '00-ZZ-000',
        carFiches: []);
    listCars.add(emptyCar);

    List<DataGridCell<dynamic>> cells = widget.dataGridRow.getCells();
    if (cells.isNotEmpty) {
      isNewCard = false;
      cells.map((e) {
        switch (e.columnName) {
          case 'sharingGuid':
            sharingGuid = e.value;
            break;
          case 'sharingCode':
            txtCode.text = e.value;
            break;
          case 'sharingDescription':
            txtDescription.text = e.value;
            break;
          case 'sharingDate':
            txtDate.text = e.value;
            break;
        }
      }).toList();

      Map body_ = {
        "sharingHeaderGuid": sharingGuid,
        "firstDate": '',
        "lastDate": '',
        "sharingCode": ''
      };
      String url_ = "${widget.companyData.serverName}Sharings/GetSharingLines";
      if (mounted) {
        Response response = await API()
            .post_(context, url_, body_, widget.companyData.userToken);
        if (response.statusCode == 200) {
          List<Car> list = carFromJson(response.body);
          list.map((e) {
            listCars.add(e);
          }).toList();
        }
      }
    } else {
      newCode();
      txtDate.text = formatDate(DateTime.now(), [dd, '.', mm, '.', yyyy]);

      Map body_ = {"status": 1, "userRoll": 2};
      String url_ = "${widget.companyData.serverName}Users/GetUsers";
      Response response =
          await API().post_(context, url_, body_, widget.companyData.userToken);
      if (response.statusCode == 200) {
        List list = jsonDecode(response.body) as List;

        list.map((e) {
          Car car = Car(
              carGuid: e['userGuid'],
              carDriver: e['userFullName'],
              carNumber: e['userCarNumber'],
              carFiches: []);
          listCars.add(car);
        }).toList();
      }
    }

    setState(() {
      isLoading = false;
    });
  }

  Future<bool> save() async {
    String msg = "";

    if (txtCode.text == "") {
      msg = "Kodu daxil edilməyib!";
    }
    // else if (listCars[0].carFiches.isNotEmpty) {
    //   msg = "Paylaşdırılmayann qaimələr mövcuddur!";
    // }

    if (msg != "") {
      ReturnMessages(context).showSnackBar(msg, 0);
      return false;
    }
    int i = 0;

    List<Car> listCarsForInsert = [];
    listCars.map((e) {
      if (i != 0) {
        listCarsForInsert.add(e);
      }
      i++;
    }).toList();

    SharingData sharingData = SharingData(
        sharingHeaderGuid: sharingGuid,
        userGuid: widget.companyData.userUID,
        code: txtCode.text,
        description: txtDescription.text,
        date: Utils().getDateFormatForInsert(txtDate.text),
        operationType: isNewCard ? 0 : 1,
        cars: listCarsForInsert);

    Map body = sharingData.toJson();

    String url_ =
        "${widget.companyData.serverName}Sharings/InsertUpdateSharing";
    Response response =
        await API().post_(context, url_, body, widget.companyData.userToken);
    if (response.statusCode == 200) {
      dynamic rslt = jsonDecode(response.body);
      dynamic result = rslt["result"];
      if (result == 0) {
        if (mounted) {
          ReturnMessages(context).showSnackBar( "Yadda saxlanıldı!", 1);
        }
        return true;
      } else if (result == 1) {
        if (mounted) {
          ReturnMessages(context)
              .showSnackBar( "Bu kodla eyni olan kart mövcuddur!", 0);
        }
        return false;
      }
      return false;
    } else {
      return false;
    }
  }

  delete() async {
    if (sharingGuid != nullGuid) {
      Map body_ = {"sharingGuid": sharingGuid};
      String url_ =
          "${widget.companyData.serverName}Sharings/DeleteSharingHeader";
      Response response =
          await API().post_(context, url_, body_, widget.companyData.userToken);
      if (response.statusCode == 200) {
        if (mounted) {
          ReturnMessages(context).showSnackBar( 'Bölgü silindi', 1);
          Navigator.pop(context);
        }
      }
    }
  }

  newCode() async {
    String url = "${widget.companyData.serverName}Sharings/GetNewCode";
    Response response =
        await API().post_(context, url, {}, widget.companyData.userToken);
    if (response.statusCode == 200) {
      dynamic rslt = jsonDecode(response.body);
      txtCode.text = rslt['result'].toString();
    }

    setState(() {});
  }

  // List<SpeedDialChild> getSpeedDialChildren() {
  //   return Widgets().getCardEditOperationMenuForSharing(context, () => save(),
  //           () => delete(), () => Navigator.pop(context), isNewCard);
  // }

  getUnSharedFichesData() async {
    setState(() {
      isFichesLoading = true;
    });

    String dateFirst = Utils().getDateFormatForInsert(txtDateFirst.text);
    String dateLast = Utils().getDateFormatForInsert(txtDateLast.text);
    Map body_ = {"firstDate": dateFirst, "lastDate": dateLast};
    String url_ = "${widget.companyData.serverName}Sharings/GetUnsharedFiches";
    Response response =
        await API().post_(context, url_, body_, widget.companyData.userToken);
    if (response.statusCode == 200) {
      List list = jsonDecode(response.body) as List;
      listCars.map((e) => e.carFiches = []).toList();
      list.map((e) {
        String carGuid = e['carGuid'];
        Fiche fiche = Fiche(
            sharingLineGuid: nullGuid,
            clientCode: e['clientCode'],
            clientDescription: e['clientDescription'],
            clientLatitude: e['clientLatitude'],
            clientLongitude: e['clientLongitude'],
            ficheSeries: e['ficheSeries'],
            ficheNumber: e['ficheNumber'],
            ficheTotal: e['ficheTotal'],
            ficheWeight: e['ficheWeight'],
            complationType: '',
            distance: e['distance'],
            status: e['status'],
            sharingCode: '',
            sharingDate: '',
            mikroOrderDate: '',
            mikroFicheDate: '',
            mikroInvoiceDate: '',
            ficheType: e['ficheType']);
        listCars.where((c) => c.carGuid == carGuid);
        listCars.map((c) {
          if (c.carGuid == carGuid) {
            c.carFiches.add(fiche);
          }
        }).toList();
      }).toList();
      listSelectedFichesByCar = listCars[0].carFiches;
    }
    isSelectedAll = false;
    setState(() {
      isFichesLoading = false;
    });
  }

  carItemsSelected(int carIndex) {
    setState(() {
      selectedCar = carIndex;
      listSelectedFichesByCar = listCars[selectedCar].carFiches;
      _searchResult = "";
      txtSearch.clear();
      isSelectedAll = false;
    });
  }

  String getStatusText(int status) {
    switch (status) {
      case 0:
        return 'Gözləmədə';
      case 1:
        return 'Yolda';
      case 2:
        return 'Ünvanda';
      case 3:
        return 'Çatdırılıb';
      case 4:
        return 'Silinib';
      case 5:
        return 'Ötürülüb';
      default:
        return '';
    }
  }

  returnStatus(Fiche fiche) {
    ShowAlertDialog().showYesNoDialog(context, 'Xəbərdarlıq',
        'Vəziyyəti başlata qaytarmaq istədiyinizə əminsinizmi?', () async {
      Map body = {'sharingLineGuid': fiche.sharingLineGuid};

      String url_ =
          "${widget.companyData.serverName}Sharings/CheckAndUpdateStatusDeliveredSharedLine";
      Response response =
          await API().post_(context, url_, body, widget.companyData.userToken);
      if (response.statusCode == 200) {
        dynamic rslt = jsonDecode(response.body);
        dynamic result = rslt["result"];
        if (result == 1) {
          if (mounted) {
            fiche.status = 0;
            ReturnMessages(context).showSnackBar( "Vəziyyəti yeniləndi!", 1);
          }
        } else if (result == 0) {
          if (mounted) {
            ReturnMessages(context).showSnackBar(
                 "Mikro-da bu sənədin fakturası mövcuddur!", 0);
          }
        }
      }
      setState(() {});
    });
  }

  @override
  void initState() {
    super.initState();
    fillFields();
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

  Widget widgetCarList() {
    return Container(
      width: 320,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          color: Colors.blueGrey.withAlpha(50)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: ListView.builder(
            scrollDirection: Axis.vertical,
            itemCount: listCars.length,
            itemBuilder: (BuildContext context, int index) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(0, 4, 12, 4),
                child: widgetCarDragItem(listCars[index]),
              );
            }),
      ),
    );
  }

  Widget widgetFicheItem(Fiche fiche) {
    List<Fiche> listFiches = [];
    listSelectedFichesByCar.map((e) {
      if (e.checked) listFiches.add(e);
    }).toList();

    return LongPressDraggable<List<Fiche>>(
      data: listFiches,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: DraggingListItem(
          dragKey: _draggableKey, ficheCount: listFiches.length),
      child: Container(
        decoration: BoxDecoration(
            border: Border.all(
                color: fiche.ficheType == 0 ? Colors.red : Colors.white,
                width: 2),
            color: Styles().getCarLineStatusColor(fiche.status),
            borderRadius: BorderRadius.circular(15)),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              const SizedBox(width: 5, child: SizedBox()),
              SizedBox(
                  width: 20,
                  child: fiche.status == 0
                      ? Checkbox(
                          value: fiche.checked,
                          onChanged: (v) {
                            setState(() {
                              fiche.checked = v!;
                            });
                          })
                      : Container()),
              const SizedBox(width: 10, child: SizedBox()),
              const SizedBox(width: 20, child: Icon(Icons.text_snippet_sharp)),
              const SizedBox(width: 15, child: SizedBox()),
              Expanded(
                  flex: 5,
                  child: Widgets()
                      .getRichText('Müştəri kodu', fiche.clientCode, 0)),
              const SizedBox(width: 10, child: SizedBox()),
              Expanded(
                  flex: 10,
                  child: Widgets()
                      .getRichText('Müştəri adı', fiche.clientDescription, 0)),
              const SizedBox(width: 10, child: SizedBox()),
              Expanded(
                  flex: 3,
                  child: Widgets().getRichText(
                      'Tipi', fiche.ficheType == 0 ? 'Q' : 'N', 0)),
              const SizedBox(width: 5, child: SizedBox()),
              Expanded(
                  flex: 3,
                  child: Widgets().getRichText(
                      'Seriya',
                      fiche.ficheSeries + ' ' + fiche.ficheNumber.toString(),
                      0)),
              const SizedBox(width: 10, child: SizedBox()),
              // Expanded(
              //     flex: 3,
              //     child: Widgets()
              //         .getRichText('Sıra', fiche.ficheNumber.toString(), 0)),
              const SizedBox(width: 10, child: SizedBox()),
              Expanded(
                  flex: 3,
                  child: Widgets()
                      .getRichText('Net', fiche.ficheTotal.toString(), 0)),
              const SizedBox(width: 10, child: SizedBox()),
              Expanded(
                  flex: 3,
                  child: Widgets()
                      .getRichText('Ağırlıq', fiche.ficheWeight.toString(), 0)),
              const SizedBox(width: 10, child: SizedBox()),
              Expanded(
                  flex: 3,
                  child: Widgets().getRichText(
                      'Vəziyyəti', getStatusText(fiche.status), 0)),
              Expanded(
                  flex: 1,
                  child: fiche.status == 3
                      ? IconButton(
                          onPressed: () => returnStatus(fiche),
                          icon: Icon(
                            Icons.settings_backup_restore,
                            color: Colors.red,
                          ),
                          tooltip: 'Başlanğıc vəziyyətə qaytar',
                        )
                      : Container()),
            ],
          ),
        ),
      ),
    );
  }

  Widget widgetFicheList() {
    return Container(
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          color: Colors.blueGrey.withAlpha(50)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: !isFichesLoading
            ? Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                        scrollDirection: Axis.vertical,
                        itemCount: listSelectedFichesByCar.length,
                        itemBuilder: (BuildContext context, int index) {
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(4, 4, 15, 4),
                            child:
                                widgetFicheItem(listSelectedFichesByCar[index]),
                          );
                        }),
                  ),
                  SizedBox(
                    height: 5,
                  ),
                  Container(
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(5)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 200,
                          child: CheckboxListTile(
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text('Hamısını seç'),
                              value: isSelectedAll,
                              onChanged: (v) {
                                setState(() {
                                  isSelectedAll = v!;
                                  listSelectedFichesByCar.forEach(
                                      (e) => e.checked = isSelectedAll);
                                });
                              }),
                        ),
                      ],
                    ),
                  )
                ],
              )
            : Widgets().setLoading('Yenilənilir...'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: const Text('Bölgü'),
          //automaticallyImplyLeading: false,
        ),
        //   floatingActionButton: Widgets().setSpeedDial(getSpeedDialChildren()),
        body: Center(
          child: !isLoading
              ? SizedBox(
                  height: double.infinity,
                  child: SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 1600),
                          decoration: BoxDecoration(
                              color: Colors.blueGrey.withAlpha(50),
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
                                            'Kodu',
                                            'Kodu daxil edin',
                                            false,
                                            false)),
                                    Expanded(
                                        flex: 2,
                                        child: isNewCard
                                            ? Widgets().getIconButtonForNewCode(
                                                newCode)
                                            : Container()),
                                    const Expanded(
                                      flex: 1,
                                      child: SizedBox(),
                                    ),
                                    Expanded(
                                      flex: 10,
                                      child: Widgets().getTextFormFieldForDate(
                                          txtDate, () async {
                                        await Utils().setDatePickerValue(
                                            txtDate, context);
                                      }, 'Tarix'),
                                    ),
                                    const Expanded(
                                      flex: 1,
                                      child: SizedBox(),
                                    ),
                                    Expanded(
                                        flex: 9,
                                        child: Widgets().getElevatedButton(
                                            'Yadda saxla', () {
                                          ShowAlertDialog().showYesNoDialog(
                                              context,
                                              'Xəbərdarlıq',
                                              'Yadda saxlamaq istədiyinizə əminsinizmi?',
                                              () async {
                                            bool result = await save();
                                            if (result && context.mounted) {
                                              Navigator.pop(context);
                                            }
                                          });
                                        }, Styles.defaultWidgetForeColor)),
                                    const Expanded(
                                      flex: 15,
                                      child: SizedBox(),
                                    ),
                                    Expanded(
                                        flex: 10,
                                        child: Widgets()
                                            .getTextFormFieldForDate(
                                                txtDateFirst, () async {
                                          await Utils().setDatePickerValue(
                                              txtDateFirst, context);
                                        }, 'İlk tarix')),
                                    const Expanded(flex: 1, child: SizedBox()),
                                    Expanded(
                                        flex: 10,
                                        child: Widgets()
                                            .getTextFormFieldForDate(
                                                txtDateLast, () async {
                                          await Utils().setDatePickerValue(
                                              txtDateLast, context);
                                        }, 'Son tarix')),
                                  ],
                                ),
                                const SizedBox(
                                  height: 10,
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 23,
                                      child: Widgets().getTextFormField(
                                          txtDescription,
                                          (v) => {},
                                          [
                                            LengthLimitingTextInputFormatter(
                                                50),
                                          ],
                                          Icons.drive_file_rename_outline,
                                          'Şərh',
                                          'Şərh daxil edin',
                                          false,
                                          false),
                                    ),
                                    const Expanded(flex: 1, child: SizedBox()),
                                    Expanded(
                                        flex: 9,
                                        child: isNewCard
                                            ? Container()
                                            : Widgets().getElevatedButton('Sil',
                                                () {
                                                ShowAlertDialog().showYesNoDialog(
                                                    context,
                                                    'Xəbərdarlıq',
                                                    'Silmək istədiyinizə əminsinizmi?',
                                                    () async {
                                                  delete();
                                                  if (context.mounted) {
                                                    Navigator.pop(context);
                                                  }
                                                });
                                              },
                                                Styles.defaultWidgetForeColor)),
                                    const Expanded(
                                      flex: 1,
                                      child: SizedBox(),
                                    ),
                                    Expanded(
                                        flex: 13, child: widgetSearchCard()),
                                    const Expanded(
                                      flex: 1,
                                      child: SizedBox(),
                                    ),
                                    Expanded(
                                        flex: 21,
                                        child: Widgets().getElevatedButton(
                                            'Məlumatları gətir',
                                            () => getUnSharedFichesData(),
                                            Styles.defaultWidgetForeColor))
                                  ],
                                ),
                                const SizedBox(
                                  height: 10,
                                ),
                                getBody(),
                              ],
                            ),
                          ),
                        ),
                      )),
                )
              : Widgets().setLoading('Yenilənilir...'),
        ));
  }
}

class DraggingListItem extends StatelessWidget {
  const DraggingListItem({
    super.key,
    required this.dragKey,
    required this.ficheCount,
  });

  final GlobalKey dragKey;
  final int ficheCount;

  @override
  Widget build(BuildContext context) {
    return FractionalTranslation(
      translation: const Offset(-0.5, -0.5),
      child: ClipRRect(
        key: dragKey,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 70,
          width: 100,
          child: Opacity(
            opacity: 0.95,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                    width: 70,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10)),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Center(
                          child: Stack(
                        children: [
                          const Icon(Icons.file_copy_outlined, size: 50),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(3, 7, 0, 0),
                            child: Center(
                              child: Text(
                                ficheCount.toString(),
                                style: const TextStyle(
                                    fontSize: 14, color: Colors.black),
                              ),
                            ),
                          )
                        ],
                      )),
                    )),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
