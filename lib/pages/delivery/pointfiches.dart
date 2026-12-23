import 'package:material_ui/material_ui.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:mplusdelivery/pages/delivery/fichedetail.dart';
import 'package:mplusdelivery/pages/delivery/ficheimages.dart';
import '../../core/services.dart';
import '../../dialog/alertdialog.dart';
import '../../model/fiche.dart';
import '../../model/points.dart';
import '../../theme/styles.dart';
import '../../util/api_errors.dart';
import '../../util/returnmessages.dart';
import '../../util/utils.dart';
import '../../widgets/widgets.dart';

/// Fiches of one client. Pops with `true` when the screen closed because no fiche is left
/// (so the delivery lists must be reloaded), `false` when it closed because loading failed.
class PointFiches extends StatefulWidget {
  const PointFiches(this.point, this.controlAddImages, {super.key});

  final Point point;
  final bool controlAddImages;

  @override
  State<PointFiches> createState() => _PointFichesState();
}

class _PointFichesState extends State<PointFiches> {
  bool isLoading = true;
  List<Fiche> listFiches = [];
  String loadingLabel = 'Yenilənilir...';

  /// Logo lists have no "Sıra": every number is 0.
  bool get hasRowNumbers => listFiches.any((f) => f.number != 0);

  Future<void> getPointFiches() async {
    if (!mounted) return;
    setState(() {
      isLoading = true;
    });

    var failed = false;
    try {
      final json = await Services.api.post(
          'LocationPoints/GetPointFiches', {'clientCode': widget.point.clientCode});
      final fiches = ficheFromJson(json);
      if (!mounted) return;
      listFiches = fiches;
    } catch (e) {
      failed = true;
      if (!mounted) return;
      reportError(context, e);
    }
    if (listFiches.isEmpty) {
      // Nothing left to deliver here: back to the delivery list.
      Navigator.pop(context, !failed);
      return;
    }
    setState(() {
      isLoading = false;
    });
  }

  Future<void> setFichePictures(Fiche fiche) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) =>
                FicheImages(fiche, widget.point.clientCode)));
    await getPointFiches();
  }

  /// Saves [fiche] with [status] and reloads the list. [prepare] mutates the fiche first.
  Future<void> _saveAndReload(Fiche fiche, int status, String label,
      String successText, void Function() prepare) async {
    setState(() {
      isLoading = true;
      loadingLabel = label;
    });
    prepare();
    final result = await Utils()
        .saveFiche(context, fiche, status, widget.point.clientCode);
    if (!mounted) return;
    if (result) {
      ReturnMessages(context).showSnackBar(successText, 1);
    } else {
      ReturnMessages(context)
          .showSnackBar('Xəta baş verdi. Yenidən yoxlayın!', 0);
    }
    // Reload after a failure too: the server may have saved the fiche anyway,
    // and [prepare] has already changed the local copy.
    await getPointFiches();
    if (!mounted) return;
    setState(() {
      // Stay on the loading screen only if the screen is about to close.
      isLoading = listFiches.isEmpty;
      loadingLabel = 'Yenilənilir...';
    });
  }

  void allDone(Fiche fiche) {
    if (widget.controlAddImages) {
      setFichePictures(fiche);
    } else {
      ShowAlertDialog().showYesNoDialog(
          context, 'Xəbərdarlıq', 'Bu sənədin təhvil verilməsinə əminsinizmi?',
          () => _saveAndReload(
              fiche, 3, 'Təhvil verilir...', 'Sənəd təhvil verildi!', () {}));
    }
  }

  void deleteFiche(Fiche fiche) {
    ShowAlertDialog().showYesNoDialog(
        context,
        'Xəbərdarlıq',
        'Bu sənədi silmək istədiyinizə əminsinizmi?',
        () => _saveAndReload(fiche, 4, 'Silinir...', 'Sənəd silindi!', () {
              for (final e in fiche.pointFicheDetails) {
                e.deliveredAmount = 0;
              }
            }));
  }

  void passToNexDayFiche(Fiche fiche) {
    ShowAlertDialog().showYesNoDialog(
        context,
        'Xəbərdarlıq',
        'Bu sənədi növbəti günə ötürmək istədiyinizə əminsinizmi?',
        () => _saveAndReload(fiche, 5, 'Ötürülür...', 'Sənəd ötürüldü!', () {
              fiche.pointFicheDetails = [];
            }));
  }

  Future<void> openFicheDetails(Fiche fiche, bool readOnly) async {
    setState(() {
      isLoading = true;
    });
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => FicheDetail(fiche, readOnly,
                widget.controlAddImages, widget.point.clientCode)));
    await getPointFiches();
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
                if (hasRowNumbers) ...[
                  const SizedBox(height: 40, child: VerticalDivider()),
                  Expanded(
                    child: Center(
                      child: Text(fiche.number.toString(), style: textStyle),
                    ),
                  ),
                ],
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
                            Padding(
                              padding: EdgeInsets.all(8.0),
                              child: IntrinsicHeight(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Center(
                                        child: Text(
                                          hasRowNumbers ? 'Seriya' : 'Nömrə',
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
