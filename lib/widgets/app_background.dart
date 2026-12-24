import 'package:material_ui/material_ui.dart';

/// Picture behind a whole screen; the Scaffold inside must be transparent.
class AppBackground extends StatelessWidget {
  const AppBackground(
      {required this.child,
      this.asset = 'assets/main_background.png',
      super.key});

  static const settings = 'assets/settings_background.png';

  final String asset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        image: DecorationImage(image: AssetImage(asset), fit: BoxFit.cover),
      ),
      child: child,
    );
  }
}
