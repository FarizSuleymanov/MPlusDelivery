import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

class Widgets {
  Widget setLoading(String label) {
    return Builder(builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SpinKitWaveSpinner(
            size: 100,
            color: scheme.primary,
            waveColor: scheme.primary,
            trackColor: scheme.primaryContainer,
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 18),
            textAlign: TextAlign.center,
          )
        ],
      );
    });
  }

  /// "header: value"; takes the colour of the surrounding text.
  Widget getRichText(String header, String value) {
    return Text.rich(
      TextSpan(
        children: <TextSpan>[
          TextSpan(text: '$header: '),
          TextSpan(
              text: value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
      textAlign: TextAlign.start,
    );
  }
}
