import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../dialog/alertdialog.dart';
import '../theme/styles.dart';

SampleItem? selectedMenu;

enum SampleItem {
  itemChange,
  itemDelete,
  itemChangeStatus,
  itemRegistrationData
}

class Widgets {
  Widget setSpeedDial(List<SpeedDialChild> children) {
    var renderOverlay = true;
    var visible = true;
    var switchLabelPosition = false;
    var mini = false;
    var closeManually = false;
    var useRAnimation = true;
    var isDialOpen = ValueNotifier<bool>(false);
    var speedDialDirection = SpeedDialDirection.up;
    var buttonSize = const Size(56.0, 56.0);
    var childrenButtonSize = const Size(56.0, 56.0);

    return SpeedDial(
      icon: Icons.edit,
      iconTheme: const IconThemeData(color: Colors.white),
      activeIcon: Icons.close,
      spacing: 3,
      mini: mini,
      openCloseDial: isDialOpen,
      childPadding: const EdgeInsets.all(5),
      spaceBetweenChildren: 4,
      dialRoot: null,
      buttonSize: buttonSize,
      //

      label: null,
      activeLabel: null,
      childrenButtonSize: childrenButtonSize,
      visible: visible,
      direction: speedDialDirection,
      switchLabelPosition: switchLabelPosition,
      closeManually: closeManually,
      renderOverlay: renderOverlay,
      onOpen: () => debugPrint('OPENING DIAL'),
      onClose: () => debugPrint('DIAL CLOSED'),
      useRotationAnimation: useRAnimation,
      elevation: 8.0,
      animationCurve: Curves.elasticInOut,
      isOpenOnStart: false,
      shape: const StadiumBorder(),
      children: children,
    );
  }

  Widget setLoading(String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SpinKitWaveSpinner(
          size: 100,
          color: Colors.lightBlue,
          waveColor: Styles.defaultWidgetForeColor,
          trackColor: Styles.scaffoldBackgroundColorLightMode,
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 18),
          textAlign: TextAlign.center,
        )
      ],
    );
  }

  Widget getCardListOperationMenu(
      void Function() rowEditTap,
      void Function() rowDeleteTap,
      void Function() rowChangeStatusTap,
      void Function() rowRegistrationDataTap,
      String selectedStatusID) {
    return PopupMenuButton<SampleItem>(
      initialValue: selectedMenu,
      tooltip: 'Siyahı',
      icon: const Icon(
        Icons.more_horiz,
        size: 24,
      ),
      onSelected: (SampleItem item) {},
      itemBuilder: (BuildContext context) => <PopupMenuEntry<SampleItem>>[
        PopupMenuItem<SampleItem>(
            value: SampleItem.itemChange,
            onTap: () {
              rowEditTap();
            },
            child: Center(
                child: Text('Dəyişdir',
                    style: TextStyle(
                      fontSize: 16,
                      color: Styles.defaultWidgetForeColor,
                    )))),
        PopupMenuItem<SampleItem>(
            value: SampleItem.itemDelete,
            onTap: () {
              rowDeleteTap();
            },
            child: Center(
                child: Text('Sil',
                    style: TextStyle(
                      fontSize: 16,
                      color: Styles.defaultWidgetForeColor,
                    )))),
        PopupMenuItem<SampleItem>(
            value: SampleItem.itemChangeStatus,
            onTap: () {
              rowChangeStatusTap();
            },
            child: Center(
                child: Text(selectedStatusID == '1' ? "Passiv et" : "Aktiv et",
                    style: TextStyle(
                      fontSize: 16,
                      color: Styles.defaultWidgetForeColor,
                    )))),
        PopupMenuItem<SampleItem>(
            value: SampleItem.itemRegistrationData,
            onTap: () {
              rowRegistrationDataTap();
            },
            child: Center(
                child: Text('Qeyd tarixçəsi',
                    style: TextStyle(
                      fontSize: 16,
                      color: Styles.defaultWidgetForeColor,
                    )))),
      ],
    );
  }

  Widget getCardListOperationMenuForSharings(void Function() rowEditTap,
      void Function() rowDeleteTap, void Function() rowRegistrationDataTap) {
    return PopupMenuButton<SampleItem>(
      initialValue: selectedMenu,
      tooltip: 'Siyahı',
      icon: const Icon(
        Icons.more_horiz,
        size: 24,
      ),
      onSelected: (SampleItem item) {},
      itemBuilder: (BuildContext context) => <PopupMenuEntry<SampleItem>>[
        PopupMenuItem<SampleItem>(
            value: SampleItem.itemChange,
            onTap: () {
              rowEditTap();
            },
            child: Center(
                child: Text('Dəyişdir',
                    style: TextStyle(
                      fontSize: 16,
                      color: Styles.defaultWidgetForeColor,
                    )))),
        PopupMenuItem<SampleItem>(
            value: SampleItem.itemDelete,
            onTap: () {
              rowDeleteTap();
            },
            child: Center(
                child: Text('Sil',
                    style: TextStyle(
                      fontSize: 16,
                      color: Styles.defaultWidgetForeColor,
                    )))),
        PopupMenuItem<SampleItem>(
            value: SampleItem.itemRegistrationData,
            onTap: () {
              rowRegistrationDataTap();
            },
            child: Center(
                child: Text('Qeyd tarixçəsi',
                    style: TextStyle(
                      fontSize: 16,
                      color: Styles.defaultWidgetForeColor,
                    )))),
      ],
    );
  }

  List<SpeedDialChild> getCardEditOperationMenu(
      BuildContext context,
      Future<bool> Function() save,
      void Function() delete,
      void Function() changeStatus,
      void Function() cancel,
      bool isNew) {
    return [
      SpeedDialChild(
        child: const Icon(Icons.save),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        label: 'Yadda saxla',
        onTap: () => ShowAlertDialog().showYesNoDialog(
            context, 'Xəbərdarlıq', 'Yadda saxlamaq istədiyinizə əminsinizmi?',
            () async {
          bool result = await save();
          if (result && context.mounted) Navigator.pop(context);
        }),
      ),
      SpeedDialChild(
        child: const Icon(Icons.delete),
        backgroundColor: Colors.redAccent,
        foregroundColor: Colors.white,
        visible: !isNew,
        label: 'Sil',
        onTap: () => ShowAlertDialog().showYesNoDialog(
            context, 'Xəbərdarlıq', 'Silmək istədiyinizə əminsinizmi?', () {
          delete();
          Navigator.pop(context);
        }),
      ),
      SpeedDialChild(
        child: const Icon(Icons.comments_disabled_outlined),
        backgroundColor: Colors.yellow,
        foregroundColor: Colors.white,
        visible: !isNew,
        label: 'Passiv et',
        onTap: () => ShowAlertDialog().showYesNoDialog(
            context, 'Xəbərdarlıq', 'Passiv etmək istədiyinizə əminsinizmi?',
            () {
          changeStatus();
          Navigator.pop(context);
        }),
      ),
      SpeedDialChild(
        child: const Icon(Icons.cancel_presentation),
        backgroundColor: Colors.deepOrangeAccent,
        foregroundColor: Colors.white,
        label: 'Ləğv et',
        onTap: () => ShowAlertDialog().showYesNoDialog(
            context, 'Xəbərdarlıq', 'Ləğv etmək istədiyinizə əminsinizmi?', () {
          cancel();
          Navigator.pop(context);
        }),
      ),
    ];
  }

  List<SpeedDialChild> getCardEditOperationMenuForSettings(
      BuildContext context, Future<bool> Function() save) {
    return [
      SpeedDialChild(
        child: const Icon(Icons.save),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        label: 'Yadda saxla',
        onTap: () => ShowAlertDialog().showYesNoDialog(
            context, 'Xəbərdarlıq', 'Yadda saxlamaq istədiyinizə əminsinizmi?',
            () async {
          await save();
        }),
      ),
    ];
  }

  List<SpeedDialChild> getCardEditOperationMenuForSharing(
      BuildContext context,
      Future<bool> Function() save,
      void Function() delete,
      void Function() cancel,
      bool isNew) {
    return [
      SpeedDialChild(
        child: const Icon(Icons.save),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        label: 'Yadda saxla',
        onTap: () => ShowAlertDialog().showYesNoDialog(
            context, 'Xəbərdarlıq', 'Yadda saxlamaq istədiyinizə əminsinizmi?',
            () async {
          bool result = await save();
          if (result && context.mounted) Navigator.pop(context);
        }),
      ),
      SpeedDialChild(
        child: const Icon(Icons.delete),
        backgroundColor: Colors.redAccent,
        foregroundColor: Colors.white,
        visible: !isNew,
        label: 'Sil',
        onTap: () => ShowAlertDialog().showYesNoDialog(
            context, 'Xəbərdarlıq', 'Silmək istədiyinizə əminsinizmi?', () {
          delete();
          Navigator.pop(context);
        }),
      ),
      SpeedDialChild(
        child: const Icon(Icons.cancel_presentation),
        backgroundColor: Colors.deepOrangeAccent,
        foregroundColor: Colors.white,
        label: 'Ləğv et',
        onTap: () => ShowAlertDialog().showYesNoDialog(
            context, 'Xəbərdarlıq', 'Ləğv etmək istədiyinizə əminsinizmi?', () {
          cancel();
          Navigator.pop(context);
        }),
      ),
    ];
  }

  Widget getTextFormField(
      TextEditingController controller,
      void Function(String newValue) onFieldSubmitted,
      List<TextInputFormatter> inputFormatters,
      IconData icon,
      String labelText,
      String hintText,
      bool validate,
      bool obscureText) {
    return TextFormField(
      controller: controller,
      inputFormatters: inputFormatters,
      obscureText: obscureText,
      decoration: InputDecoration(
        focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.transparent, width: 0),
            borderRadius: BorderRadius.all(Radius.circular(10))),
        enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.transparent, width: 0),
            borderRadius: BorderRadius.all(Radius.circular(10))),
        prefixIcon: Icon(
          icon,
          color: Styles.defaultWidgetForeColor,
        ),
        filled: true,
        fillColor: Colors.white.withAlpha(200),
        labelText: labelText,
        hintText: hintText,
        labelStyle: TextStyle(color: Styles.defaultWidgetForeColor),
        errorText: validate ? "Bu sahə boş ola bilməz!" : null,
      ),
      onFieldSubmitted: (value) {
        onFieldSubmitted(value);
      },
    );
  }

  Widget getDropDownList(
      void Function(String? newValue_) onChanged,
      String? selectedID,
      List<DropdownMenuItem<String>> items,
      String labelText,
      String hintText,
      IconData icon) {
    return DropdownButtonFormField(
      decoration: InputDecoration(
        focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.transparent, width: 0),
            borderRadius: BorderRadius.all(Radius.circular(10))),
        enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.transparent, width: 0),
            borderRadius: BorderRadius.all(Radius.circular(10))),
        prefixIcon: Icon(
          icon,
          color: Styles.defaultWidgetForeColor,
        ),
        filled: true,
        fillColor: Colors.white.withAlpha(200),
        labelText: labelText,
        hintText: hintText,
        labelStyle: TextStyle(color: Styles.defaultWidgetForeColor),
      ),
      items: items,
      onChanged: (String? newVal) {
        onChanged(newVal!);
      },
      initialValue: selectedID,
    );
  }

  Widget getTextFormFieldForDate(
    TextEditingController controller,
    void Function() onTap,
    String labelText,
  ) {
    return TextFormField(
      controller: controller,
      obscureText: false,
      readOnly: true,
      decoration: InputDecoration(
        focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.transparent, width: 0),
            borderRadius: BorderRadius.all(Radius.circular(10))),
        enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.transparent, width: 0),
            borderRadius: BorderRadius.all(Radius.circular(10))),
        prefixIcon: Icon(
          Icons.calendar_month,
          color: Styles.defaultWidgetForeColor,
        ),
        filled: true,
        fillColor: Colors.white.withAlpha(200),
        labelText: labelText,
        labelStyle: TextStyle(color: Styles.defaultWidgetForeColor),
      ),
      onTap: () {
        onTap();
      },
    );
  }

  Widget getIconButtonForNewCode(VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: IconButton(
        onPressed: () {
          onPressed();
        },
        icon: const Icon(Icons.sync),
        tooltip: 'Yeni kod ver',
      ),
    );
  }

  Widget getElevatedButton(
      String label, VoidCallback onPressed, Color backgroundColor) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
          backgroundColor: backgroundColor,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 25)),
      onPressed: () {
        onPressed();
      },
      child: Text(label,
          style: const TextStyle(color: Colors.white, fontSize: 20)),
    );
  }

  Widget getRichText(String header, String value, int colorType) {
    return RichText(
      textAlign: TextAlign.start,
      text: TextSpan(
        style: const TextStyle(color: Colors.black),
        children: <TextSpan>[
          TextSpan(
              text: '$header: ',
              style: TextStyle(
                  color: colorType == 0 ? Colors.black : Colors.white)),
          TextSpan(
              text: value,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colorType == 0 ? Colors.black : Colors.white)),
        ],
      ),
    );
  }

  Widget getCheckedBox(bool value, void Function(bool newValue) onChanged,
      String title, IconData icon) {
    return Container(
      height: 57,
      constraints: const BoxConstraints(maxWidth: 1200),
      decoration: BoxDecoration(
          color: Colors.white.withAlpha(200),
          borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Icon(
              icon,
              color: Styles.defaultWidgetForeColor,
            ),
          ),
          Expanded(
              child: CheckboxListTile(
            value: value,
            onChanged: (bool? v) {
              onChanged(v!);
            },
            title: Text(
              title,
              style: TextStyle(color: Styles.defaultWidgetForeColor),
            ),
            controlAffinity: ListTileControlAffinity.trailing,
          )),
        ],
      ),
    );
  }
}
