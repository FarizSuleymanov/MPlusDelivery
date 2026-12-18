import 'package:material_ui/material_ui.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:http/http.dart';
import 'package:mplusdelivery/model/userparams.dart';
import 'package:mplusdelivery/pages/delivery/fichedetail.dart';
import 'package:mplusdelivery/pages/delivery/ficheimages.dart';
import '../../dialog/alertdialog.dart';
import '../../model/fiche.dart';
import '../../model/points.dart';
import '../../theme/styles.dart';
import '../../util/api.dart';
import '../../util/returnmessages.dart';
import '../../util/utils.dart';
import '../../widgets/widgets.dart';

class PointFiches extends StatefulWidget {
  const PointFiches(this.companyData, this.point, this.controlAddImages,
      {super.key});

  final CompanyData companyData;
  final Point point;
  final bool controlAddImages;

  @override
  State<PointFiches> createState() => _PointFichesState();
}

class _PointFichesState extends State<PointFiches> {
  bool isLoading = true;
  List<Fiche> listFiches = [];
  String loadingLabel = 'Yenilənilir...';

  Future<void> getPointFiches() async {
    setState(() {
      isLoading = true;
    });

    Map body = {"clientCode": widget.point.clientCode};

    String url_ =
        "${widget.companyData.serverName}LocationPoints/GetPointFiches";

    if (mounted) {
      Response response =
          await API().post_(context, url_, body, widget.companyData.userToken);
      if (response.statusCode == 200) {
        listFiches = ficheFromJson(response.body);
      }
    }
    if (listFiches.isEmpty && mounted) {
      Navigator.pushNamed(context, '/delivery');
      dispose();
      return;
    }
    setState(() {
      isLoading = false;
    });
  }

  setFichePictures(Fiche fiche) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => FicheImages(
                widget.companyData, fiche, widget.point.clientCode)));
    if (mounted) {
      getPointFiches();
    }
  }

  allDone(Fiche fiche) {
    setState(() {
      isLoading = true;
      loadingLabel = 'Təhvil verilir...';
    });
    if (widget.controlAddImages) {
      setFichePictures(fiche);
    } else {
      ShowAlertDialog().showYesNoDialog(
          context, 'Xəbərdarlıq', 'Bu sənədin təhvil verilməsinə əminsinizmi?',
          () async {
        bool result = await Utils().saveFiche(
            context, widget.companyData, fiche, 3, widget.point.clientCode);
        if (result && mounted) {
          getPointFiches();
          ReturnMessages(context).showSnackBar( 'Sənəd təhvil verildi!', 1);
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
  }

  deleteFiche(Fiche fiche) {
    ShowAlertDialog().showYesNoDialog(
        context, 'Xəbərdarlıq', 'Bu sənədi silmək istədiyinizə əminsinizmi?',
        () async {
      setState(() {
        isLoading = true;
        loadingLabel = 'Silinir...';
      });
      fiche.pointFicheDetails.map((e) => e.deliveredAmount = 0).toList();

      bool result = await Utils().saveFiche(
          context, widget.companyData, fiche, 4, widget.point.clientCode);
      if (result && mounted) {
        getPointFiches();
        ReturnMessages(context).showSnackBar( 'Sənəd silindi!', 1);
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

  passToNexDayFiche(Fiche fiche) {
    ShowAlertDialog().showYesNoDialog(context, 'Xəbərdarlıq',
        'Bu sənədi növbəti günə ötürmək istədiyinizə əminsinizmi?', () async {
      setState(() {
        isLoading = true;
        loadingLabel = 'Ötürülür...';
      });
      fiche.pointFicheDetails = [];
      bool result = await Utils().saveFiche(
          context, widget.companyData, fiche, 5, widget.point.clientCode);
      if (result && mounted) {
        getPointFiches();
        ReturnMessages(context).showSnackBar( 'Sənəd ötürüldü!', 1);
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

  openFicheDetails(Fiche fiche, bool readOnly) async {
    setState(() {
      isLoading = true;
    });
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => FicheDetail(widget.companyData, fiche,
                readOnly, widget.controlAddImages, widget.point.clientCode)));
    if (mounted) {
      getPointFiches();
    }
  }

  @override
  void initState() {
    super.initState();
    getPointFiches();
  }

  Widget getFicheCard(Fiche fiche, int index) {
    TextStyle textStyle = TextStyle(
        fontWeight: FontWeight.normal,
        fontSize: 18,
        color: fiche.ficheType == 0 ? Colors.red : Colors.black);
    return Slidable(
      key: ValueKey(index),
      endActionPane: ActionPane(
        extentRatio: 0.7,
        motion: const ScrollMotion(),
        children: [
          SlidableAction(
            borderRadius: BorderRadius.circular(15),
            onPressed: (_) => allDone(fiche),
            backgroundColor: Styles.carFinishedStatus,
            foregroundColor: Colors.white,
            icon: Icons.done_all,
            label: 'Tam təhvil',
            flex: 2,
            padding: const EdgeInsets.all(1),
          ),
          SlidableAction(
            borderRadius: BorderRadius.circular(15),
            onPressed: (_) => openFicheDetails(fiche, false),
            backgroundColor: Styles.carOnTheWayStatus,
            foregroundColor: Colors.white,
            icon: Icons.done,
            label: 'Natamam təhvil',
            flex: 3,
            padding: const EdgeInsets.all(1),
          )
        ],
      ),
      startActionPane: ActionPane(
        extentRatio: 0.7,
        motion: const ScrollMotion(),
        children: [
          SlidableAction(
            borderRadius: BorderRadius.circular(15),
            onPressed: (_) => deleteFiche(fiche),
            backgroundColor: Styles.scaffoldNegativeColor,
            foregroundColor: Colors.white,
            icon: Icons.delete,
            label: 'Sil',
            flex: 2,
            padding: const EdgeInsets.all(1),
          ),
          SlidableAction(
            borderRadius: BorderRadius.circular(15),
            onPressed: (_) => passToNexDayFiche(fiche),
            backgroundColor: Styles.defaultSelectedCar,
            foregroundColor: Colors.white,
            icon: Icons.next_plan_outlined,
            label: 'Növbəti günə ötür',
            flex: 3,
            padding: const EdgeInsets.all(1),
          )
        ],
      ),
      child: GestureDetector(
        onTap: () => openFicheDetails(fiche, true),
        child: Card(
          color: fiche.hasPassedFiche
              ? Styles.scaffoldBackgroundColorLightMode
              : Colors.white,
          child: SizedBox(
            height: 80,
            child: Row(
              children: [
                Expanded(
                  child: Center(
                    child: Text(fiche.series, style: textStyle),
                  ),
                ),
                const SizedBox(height: 40, child: VerticalDivider()),
                Expanded(
                  child: Center(
                    child: Text(fiche.number.toString(), style: textStyle),
                  ),
                ),
                const SizedBox(height: 40, child: VerticalDivider()),
                Expanded(
                  child: Center(
                    child: Text(fiche.total.toString(), style: textStyle),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Qaimələr'),
      ),
      body: !isLoading
          ? Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Center(
                        child: Text(
                      widget.point.clientName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 18),
                      textAlign: TextAlign.center,
                    )),
                  ),
                  Expanded(
                    child: Container(
                        decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(15)),
                        child: Column(
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(8.0),
                              child: IntrinsicHeight(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Center(
                                        child: Text(
                                          'Seriya',
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16),
                                        ),
                                      ),
                                    ),
                                    VerticalDivider(),
                                    Expanded(
                                      child: Center(
                                        child: Text(
                                          'Sıra',
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16),
                                        ),
                                      ),
                                    ),
                                    VerticalDivider(),
                                    Expanded(
                                      child: Center(
                                        child: Text(
                                          'Məbləğ',
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Expanded(
                              child: SlidableAutoCloseBehavior(
                                child: ListView.builder(
                                  scrollDirection: Axis.vertical,
                                  itemCount: listFiches.length,
                                  itemBuilder:
                                      (BuildContext context, int index) {
                                    return Container(
                                      key: Key('$index'),
                                      child: getFicheCard(
                                          listFiches[index], index),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        )),
                  ),
                ],
              ),
            )
          : Center(child: Widgets().setLoading(loadingLabel)),
    );
  }
}
