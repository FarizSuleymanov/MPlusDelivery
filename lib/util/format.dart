/// Quantity without a trailing ".0".
String formatQuantity(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toString();

String formatMoney(double value) => value.toStringAsFixed(2);
