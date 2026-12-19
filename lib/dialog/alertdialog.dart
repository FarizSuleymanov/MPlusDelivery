import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mplusdelivery/model/fiche.dart';
import 'package:mplusdelivery/util/returnmessages.dart';
import 'package:mplusdelivery/widgets/widgets.dart';
import '../theme/styles.dart';

class ShowAlertDialog {
  Future<void> showYesNoDialog(BuildContext context, String header,
      String message, VoidCallback onPressedYes) async {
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
              child: const Text('Bəli'),
              onPressed: () {
                Navigator.of(context).pop();
                onPressedYes();
              },
            ),
            TextButton(
              child: const Text('Xeyr'),
              onPressed: () {
                Navigator.of(context).pop();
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
              child: const Text('Xeyr'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Bəli'),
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
    txtAmount =
        TextEditingController(text: widget.ficheDetail.deliveredAmount.toString());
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
      txtAmount.text = ficheDetail.amount.toString();
      ReturnMessages(context).showSnackBar(
          'Sifariş miqdarından artıq daxil edə bilməzsiniz!', 0);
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
              Widgets().getRichText('Adı', ficheDetail.itemName, 0),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Expanded(
                    child: Center(
                      child: Widgets()
                          .getRichText('Kodu', ficheDetail.itemCode, 0),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Widgets().getRichText(
                          'Midar', ficheDetail.amount.toString(), 0),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child:
                          Widgets().getRichText('Vahidi', ficheDetail.unit, 0),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                onTap: () => txtAmount.selection = TextSelection(
                    baseOffset: 0, extentOffset: txtAmount.value.text.length),
                controller: txtAmount,
                inputFormatters: [
                  FilteringTextInputFormatter.deny(',', replacementString: '.'),
                  FilteringTextInputFormatter.allow(RegExp(r'(^\d*\.?\d{0,4})')),
                ],
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  focusedBorder: const UnderlineInputBorder(
                      borderSide:
                          BorderSide(color: Colors.transparent, width: 0),
                      borderRadius: BorderRadius.all(Radius.circular(10))),
                  enabledBorder: const UnderlineInputBorder(
                      borderSide:
                          BorderSide(color: Colors.transparent, width: 0),
                      borderRadius: BorderRadius.all(Radius.circular(10))),
                  prefixIcon: Icon(
                    Icons.warehouse,
                    color: Styles.defaultWidgetForeColor,
                  ),
                  filled: true,
                  fillColor: Colors.white.withAlpha(200),
                  labelText: 'Miqdar',
                  hintText: 'Miqdar daxil et',
                  labelStyle: TextStyle(color: Styles.defaultWidgetForeColor),
                ),
              )
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _confirm,
          child: const Text('Oldu'),
        ),
      ],
    );
  }
}
