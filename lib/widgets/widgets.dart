import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../theme/styles.dart';

class Widgets {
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
}
