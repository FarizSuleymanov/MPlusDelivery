import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../util/format.dart';
import 'package:mplusdelivery/model/fiche.dart';
import 'package:mplusdelivery/util/returnmessages.dart';
import 'package:mplusdelivery/widgets/widgets.dart';

class ShowAlertDialog {
  Future<void> showYesNoDialog(BuildContext context, String header,
      String message, VoidCallback onPressedYes,
      {String yes = 'Bəli', String no = 'Xeyr'}) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // user must tap button!
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(header),
          content: SingleChildScrollView(
            child: ListBody(
              children: [
                Text(message),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(no),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text(yes),
              onPressed: () {
                Navigator.of(context).pop();
                onPressedYes();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> showInputItemAmountDialog(
      BuildContext context, PointFicheDetail ficheDetail) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // user must tap button!
      builder: (BuildContext context) => _AmountDialog(ficheDetail),
    );
  }

  Future<void> removeImageFromList(
      BuildContext context, List<Uint8List> imageList, int index) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // user must tap button!
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Xəbərdarlıq'),
          content: const SingleChildScrollView(
            child: ListBody(
              children: [
                Text('Şəkli silmək istədiyinizə əminsinizmi?'),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Ləğv et'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Sil'),
              onPressed: () {
                imageList.removeAt(index);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}

class _AmountDialog extends StatefulWidget {
  const _AmountDialog(this.ficheDetail);

  final PointFicheDetail ficheDetail;

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  late final TextEditingController txtAmount;

  @override
  void initState() {
    super.initState();
    txtAmount = TextEditingController(
        text: formatQuantity(widget.ficheDetail.deliveredAmount));
  }

  @override
  void dispose() {
    txtAmount.dispose();
    super.dispose();
  }

  void _confirm() {
    final ficheDetail = widget.ficheDetail;
    final deliveredAmount = double.tryParse(txtAmount.text) ?? 0;
    if (deliveredAmount > ficheDetail.amount) {
      txtAmount.text = formatQuantity(ficheDetail.amount);
      ReturnMessages(context)
          .showSnackBar('Sifariş miqdarından artıq daxil edə bilməzsiniz!', 0);
    } else {
      ficheDetail.deliveredAmount = deliveredAmount;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ficheDetail = widget.ficheDetail;
    return AlertDialog(
      title: const Text('Miqdar daxil et'),
      content: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(2.0),
          child: Column(
            children: [
              Widgets().getRichText('Ad', ficheDetail.itemName),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    Widgets().getRichText('Kod', ficheDetail.itemCode),
                    Widgets().getRichText(
                        'Miqdar', formatQuantity(ficheDetail.amount)),
                    Widgets().getRichText('Vahid', ficheDetail.unit),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                onTap: () => txtAmount.selection = TextSelection(
                    baseOffset: 0, extentOffset: txtAmount.value.text.length),
                controller: txtAmount,
                inputFormatters: [
                  FilteringTextInputFormatter.deny(',', replacementString: '.'),
                  FilteringTextInputFormatter.allow(
                      RegExp(r'(^\d*\.?\d{0,4})')),
                ],
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.warehouse),
                  labelText: 'Miqdar',
                  hintText: 'Miqdar daxil et',
                ),
              )
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Ləğv et'),
        ),
        TextButton(
          onPressed: _confirm,
          child: const Text('Təsdiq et'),
        ),
      ],
    );
  }
}
