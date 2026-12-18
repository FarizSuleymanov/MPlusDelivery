import 'package:material_ui/material_ui.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:mplusdelivery/model/userparams.dart';
import '../../dialog/alertdialog.dart';
import '../../model/fiche.dart';
import '../../theme/styles.dart';
import '../../util/returnmessages.dart';
import '../../util/utils.dart';
import '../../widgets/widgets.dart';
import 'ficheimages.dart';

class FicheDetail extends StatefulWidget {
  const FicheDetail(this.companyData, this.fiche, this.readOnly,
      this.controlAddImages, this.clientCode,
      {super.key});

  final CompanyData companyData;
  final Fiche fiche;
  final bool readOnly;
  final bool controlAddImages;
  final String clientCode;

  @override
  State<FicheDetail> createState() => _FicheDetailState();
}

class _FicheDetailState extends State<FicheDetail> {
  bool isLoading = false;
  String loadingLabel = 'Yenilənilir...';

  setAmount(PointFicheDetail ficheDetail, int index, int type) async {
    if (type == 0) {
      await ShowAlertDialog().showInputItemAmountDialog(context, ficheDetail);
    } else {
      ficheDetail.deliveredAmount = 0;
    }
    setState(() {
      widget.fiche.pointFicheDetails[index] = ficheDetail;
    });
  }

  setFichePictures(Fiche fiche) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) =>
                FicheImages(widget.companyData, fiche, widget.clientCode)));
    if (mounted) {
      Navigator.pop(context);
    }
  }

  allDone(Fiche fiche) {
    if (widget.controlAddImages) {
      setFichePictures(fiche);
    } else {
      ShowAlertDialog().showYesNoDialog(
          context, 'Xəbərdarlıq', 'Bu sənəd təhvil verilməsinə əminsinizmi?',
          () async {
        setState(() {
          isLoading = true;
          loadingLabel = 'Təhvil verilir...';
        });
        bool result = await Utils().saveFiche(
            context, widget.companyData, fiche, 3, widget.clientCode);
        if (result && mounted) {
          Navigator.pop(context);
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

  Color getCardColor(PointFicheDetail ficheDetail) {
    if (ficheDetail.deliveredAmount == ficheDetail.amount) {
      return Colors.white;
    } else if (ficheDetail.deliveredAmount == 0) {
      return Styles.scaffoldNegativeColor;
    } else {
      return Styles.carOnTheWayStatus;
    }
  }

  Widget getFicheDetailCardSub(PointFicheDetail ficheDetail, int index) {
    int textColorType =
        ficheDetail.deliveredAmount == ficheDetail.amount ? 0 : 1;

    return Card(
      color: getCardColor(ficheDetail),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Widgets().getRichText('Sıra',
                      (ficheDetail.lineNo + 1).toString(), textColorType),
                ),
                Expanded(
                  flex: 3,
                  child: Widgets()
                      .getRichText('Kodu', ficheDetail.itemCode, textColorType),
                ),
                Expanded(
                  flex: 2,
                  child: Widgets().getRichText(
                      'Cəmi', ficheDetail.lineTotal.toString(), textColorType),
                ),
              ],
            ),
            const SizedBox(
              height: 10,
            ),
            Widgets().getRichText('Adı', ficheDetail.itemName, textColorType),
            const SizedBox(
              height: 10,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Expanded(
                  child: Widgets().getRichText(
                      'Miqdar', ficheDetail.amount.toString(), textColorType),
                ),
                Expanded(
                  child: Widgets().getRichText('Təhvil',
                      ficheDetail.deliveredAmount.toString(), textColorType),
                ),
                Expanded(
                  child: Widgets()
                      .getRichText('Vahidi', ficheDetail.unit, textColorType),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget getFicheDetailCard(PointFicheDetail ficheDetail, int index) {
    return widget.readOnly
        ? getFicheDetailCardSub(ficheDetail, index)
        : Slidable(
            key: ValueKey(index),
            endActionPane: ActionPane(
              motion: const ScrollMotion(),
              children: [
                SlidableAction(
                  borderRadius: BorderRadius.circular(15),
                  onPressed: (_) => setAmount(ficheDetail, index, 0),
                  backgroundColor: Styles.carOnTheWayStatus,
                  foregroundColor: Colors.white,
                  icon: Icons.warehouse,
                  label: 'Miqdar daxil et',
                )
              ],
            ),
            startActionPane: ActionPane(
              motion: const ScrollMotion(),
              children: [
                SlidableAction(
                  borderRadius: BorderRadius.circular(15),
                  onPressed: (_) => setAmount(ficheDetail, index, 1),
                  backgroundColor: Styles.scaffoldNegativeColor,
                  foregroundColor: Colors.white,
                  icon: Icons.delete,
                  label: 'Təhvil alınmadı',
                )
              ],
            ),
            child: getFicheDetailCardSub(ficheDetail, index),
          );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Qaimə təfərrüatı'),
      ),
      floatingActionButton: widget.readOnly
          ? null
          : FloatingActionButton(
              onPressed: () => allDone(widget.fiche),
              backgroundColor: Colors.green,
              child: const Icon(
                Icons.save,
                color: Colors.white,
              ),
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
                      'Seriya: ${widget.fiche.series} Sıra: ${widget.fiche.number}',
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
                        child: SlidableAutoCloseBehavior(
                          child: ListView.builder(
                            scrollDirection: Axis.vertical,
                            itemCount: widget.fiche.pointFicheDetails.length,
                            itemBuilder: (BuildContext context, int index) {
                              return Container(
                                key: Key('$index'),
                                child: getFicheDetailCard(
                                    widget.fiche.pointFicheDetails[index],
                                    index),
                              );
                            },
                          ),
                        )),
                  ),
                ],
              ),
            )
          : Center(
              child: Widgets().setLoading(loadingLabel),
            ),
    );
  }
}
