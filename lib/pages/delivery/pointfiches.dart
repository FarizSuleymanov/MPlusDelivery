import '../../widgets/app_bar_parts.dart';
import '../../widgets/app_background.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:mplusdelivery/pages/delivery/fichedetail.dart';
import 'package:mplusdelivery/pages/delivery/ficheimages.dart';
import '../../core/services.dart';
import '../../dialog/alertdialog.dart';
import '../../model/fiche.dart';
import '../../model/points.dart';
import '../../theme/app_colors.dart';
import '../../util/api_errors.dart';
import '../../util/returnmessages.dart';
import '../../util/utils.dart';
import '../../widgets/fiche_card.dart';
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
  String loadingLabel = 'Yenilənir...';

  Future<void> getPointFiches() async {
    if (!mounted) return;
    setState(() {
      isLoading = true;
    });

    var failed = false;
    try {
      final json = await Services.api.post('LocationPoints/GetPointFiches',
          {'clientCode': widget.point.clientCode});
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
            builder: (context) => FicheImages(fiche, widget.point.clientCode)));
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
          .showSnackBar('Xəta baş verdi. Yenidən cəhd edin!', 0);
    }
    // Reload after a failure too: the server may have saved the fiche anyway,
    // and [prepare] has already changed the local copy.
    await getPointFiches();
    if (!mounted) return;
    setState(() {
      // Stay on the loading screen only if the screen is about to close.
      isLoading = listFiches.isEmpty;
      loadingLabel = 'Yenilənir...';
    });
  }

  void allDone(Fiche fiche) {
    if (widget.controlAddImages) {
      setFichePictures(fiche);
    } else {
      ShowAlertDialog().showYesNoDialog(
          context,
          'Təsdiq',
          '${fiche.title} tam təhvil verilsin?',
          () => _saveAndReload(
              fiche, 3, 'Təhvil verilir...', 'Qaimə təhvil verildi!', () {}),
          yes: 'Təhvil ver',
          no: 'Ləğv et');
    }
  }

  void deleteFiche(Fiche fiche) {
    ShowAlertDialog().showYesNoDialog(
        context,
        'Təsdiq',
        '${fiche.title} silinsin?',
        () => _saveAndReload(fiche, 4, 'Silinir...', 'Qaimə silindi!', () {
              for (final e in fiche.pointFicheDetails) {
                e.deliveredAmount = 0;
              }
            }),
        yes: 'Sil',
        no: 'Ləğv et');
  }

  void passToNexDayFiche(Fiche fiche) {
    ShowAlertDialog().showYesNoDialog(
        context,
        'Təsdiq',
        '${fiche.title} növbəti günə ötürülsün?',
        () => _saveAndReload(
                fiche, 5, 'Ötürülür...', 'Qaimə növbəti günə ötürüldü!', () {
              fiche.pointFicheDetails = [];
            }),
        yes: 'Ötür',
        no: 'Ləğv et');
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
    return Slidable(
      key: ValueKey(index),
      endActionPane: ActionPane(
        extentRatio: 0.7,
        motion: const ScrollMotion(),
        children: [
          SlidableAction(
            borderRadius: BorderRadius.circular(15),
            onPressed: (_) => allDone(fiche),
            backgroundColor: AppColors.done,
            foregroundColor: Colors.white,
            icon: Icons.done_all,
            label: 'Tam təhvil',
            flex: 2,
            padding: const EdgeInsets.all(1),
          ),
          SlidableAction(
            borderRadius: BorderRadius.circular(15),
            onPressed: (_) => openFicheDetails(fiche, false),
            backgroundColor: AppColors.onTheWay,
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
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
            icon: Icons.delete,
            label: 'Sil',
            flex: 2,
            padding: const EdgeInsets.all(1),
          ),
          SlidableAction(
            borderRadius: BorderRadius.circular(15),
            onPressed: (_) => passToNexDayFiche(fiche),
            backgroundColor: AppColors.nextDay,
            foregroundColor: Colors.white,
            icon: Icons.next_plan_outlined,
            label: 'Növbəti günə ötür',
            flex: 3,
            padding: const EdgeInsets.all(1),
          )
        ],
      ),
      child: FicheCard(
        fiche: fiche,
        onOpen: () => openFicheDetails(fiche, true),
        onDeliverAll: () => allDone(fiche),
        onDeliverPart: () => openFicheDetails(fiche, false),
        onMove: () => passToNexDayFiche(fiche),
        onDelete: () => deleteFiche(fiche),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
        child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const AppTitle('Qaimələr'),
      ),
      body: !isLoading
          ? Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    widget.point.clientName,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 18),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  child: SlidableAutoCloseBehavior(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                      itemCount: listFiches.length,
                      itemBuilder: (context, index) =>
                          getFicheCard(listFiches[index], index),
                    ),
                  ),
                ),
              ],
            )
          : Center(child: Widgets().setLoading(loadingLabel)),
    ));
  }
}
