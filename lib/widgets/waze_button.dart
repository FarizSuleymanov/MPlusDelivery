import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../model/points.dart';

/// Opens navigation to the client in Waze.
class WazeButton extends StatelessWidget {
  const WazeButton(this.point, {super.key});

  final Point point;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Waze',
      onPressed: () => launchUrl(Uri.parse(
          'https://waze.com/ul?ll=${point.clientLatitude},${point.clientLongitude}&navigate=yes&zoom=17')),
      icon: Image.asset('assets/waze.png', height: 50, fit: BoxFit.fill),
    );
  }
}
