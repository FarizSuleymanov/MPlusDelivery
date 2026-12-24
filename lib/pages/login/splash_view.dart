import 'package:material_ui/material_ui.dart';

/// Opening picture, shown while the saved session is checked.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.expand(
      child:
          Image(image: AssetImage('assets/pre_opening.png'), fit: BoxFit.cover),
    );
  }
}
