import '../../widgets/app_bar_parts.dart';
import '../../widgets/app_background.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../dialog/alertdialog.dart';
import '../../model/fiche.dart';
import '../../theme/app_colors.dart';
import '../../util/format.dart';
import '../../util/returnmessages.dart';
import '../../util/utils.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/widgets.dart';
import 'ficheimages.dart';

class FicheDetail extends StatefulWidget {
  const FicheDetail(
      this.fiche, this.readOnly, this.controlAddImages, this.clientCode,
      {super.key});

  final Fiche fiche;
  final bool readOnly;
  final bool controlAddImages;
  final String clientCode;

  @override
  State<FicheDetail> createState() => _FicheDetailState();
}

class _FicheDetailState extends State<FicheDetail> {
  bool isLoading = false;
  String loadingLabel = 'Yenilənir...';

  Future<void> setAmount(
      PointFicheDetail ficheDetail, int index, int type) async {
    if (type == 0) {
      await ShowAlertDialog().showInputItemAmountDialog(context, ficheDetail);
    } else {
      ficheDetail.deliveredAmount = 0;
    }
    if (!mounted) return;
    setState(() {
      widget.fiche.pointFicheDetails[index] = ficheDetail;
    });
  }

  Future<void> setFichePictures(Fiche fiche) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => FicheImages(fiche, widget.clientCode)));
    if (mounted) {
      Navigator.pop(context);
    }
  }

  void allDone(Fiche fiche) {
    if (widget.controlAddImages) {
      setFichePictures(fiche);
    } else {
      ShowAlertDialog().showYesNoDialog(
          context, 'Təsdiq', '${fiche.title} təhvil verilsin?', () async {
        setState(() {
          isLoading = true;
          loadingLabel = 'Təhvil verilir...';
        });
        final result =
            await Utils().saveFiche(context, fiche, 3, widget.clientCode);
        if (!mounted) return;
        if (result) {
          Navigator.pop(context);
          ReturnMessages(context).showSnackBar('Qaimə təhvil verildi!', 1);
          return;
        }
        ReturnMessages(context)
            .showSnackBar('Xəta baş verdi. Yenidən cəhd edin!', 0);
        setState(() {
          isLoading = false;
          loadingLabel = 'Yenilənir...';
        });
      }, yes: 'Təhvil ver', no: 'Ləğv et');
    }
  }

  /// +1 / -1, kept between zero and the ordered amount.
  void stepAmount(PointFicheDetail line, int delta) {
    final next = (line.deliveredAmount + delta).clamp(0.0, line.amount);
    setState(() {
      // Quantities have at most 4 decimals; drop floating point noise.
      line.deliveredAmount = (next * 10000).round() / 10000;
    });
  }

  Widget getLineCard(PointFicheDetail line, int index) {
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(color: scheme.onSurfaceVariant);
    final full = line.deliveredAmount == line.amount;
    final none = !full && line.deliveredAmount == 0;
    final color = full ? null : (none ? AppColors.danger : AppColors.onTheWay);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: color == null
            ? BorderSide.none
            : BorderSide(color: color, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(line.itemName,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
                '${line.lineNo + 1}. Kod: ${line.itemCode} · '
                'Cəmi: ${formatMoney(line.lineTotal)}',
                style: muted),
            const SizedBox(height: 8),
            Row(
              children: [
                if (!widget.readOnly)
                  IconButton.outlined(
                    tooltip: 'Azalt',
                    onPressed: line.deliveredAmount > 0
                        ? () => stepAmount(line, -1)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                Expanded(
                  child: InkWell(
                    onTap: widget.readOnly
                        ? null
                        : () => setAmount(line, index, 0),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        '${formatQuantity(line.deliveredAmount)} / '
                        '${formatQuantity(line.amount)} ${line.unit}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
                if (!widget.readOnly)
                  IconButton.outlined(
                    tooltip: 'Artır',
                    onPressed: full ? null : () => stepAmount(line, 1),
                    icon: const Icon(Icons.add),
                  ),
              ],
            ),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (color != null)
                  StatusBadge(
                      label: none ? 'Təhvil alınmadı' : 'Natamam',
                      icon: none ? Icons.close : Icons.timelapse,
                      color: color),
                if (!widget.readOnly && !none)
                  TextButton(
                    onPressed: () => setAmount(line, index, 1),
                    child: const Text('Alınmadı'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget getFicheDetailCard(PointFicheDetail line, int index) {
    if (widget.readOnly) return getLineCard(line, index);
    return Slidable(
      key: ValueKey(index),
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        children: [
          SlidableAction(
            borderRadius: BorderRadius.circular(15),
            onPressed: (_) => setAmount(line, index, 0),
            backgroundColor: AppColors.onTheWay,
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
            onPressed: (_) => setAmount(line, index, 1),
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
            icon: Icons.delete,
            label: 'Təhvil alınmadı',
          )
        ],
      ),
      child: getLineCard(line, index),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.fiche.pointFicheDetails;
    return AppBackground(
        child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const AppTitle('Qaimə təfərrüatı'),
      ),
      bottomNavigationBar: widget.readOnly || isLoading
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.done,
                      foregroundColor: Colors.white),
                  onPressed: () => allDone(widget.fiche),
                  icon: const Icon(Icons.done_all),
                  label: const Text('Təhvil ver'),
                ),
              ),
            ),
      body: !isLoading
          ? Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    widget.fiche.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 18),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  child: SlidableAutoCloseBehavior(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                      itemCount: lines.length,
                      itemBuilder: (context, index) =>
                          getFicheDetailCard(lines[index], index),
                    ),
                  ),
                ),
              ],
            )
          : Center(
              child: Widgets().setLoading(loadingLabel),
            ),
    ));
  }
}
