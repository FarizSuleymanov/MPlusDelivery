import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

/// Screen title in a white pill, as in MPlus Pro 3.
class AppTitle extends StatelessWidget {
  const AppTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: AppColors.dark)),
      ),
    );
  }
}

/// White rounded square behind the icon of an app bar button.
class SquareIcon extends StatelessWidget {
  const SquareIcon(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, size: 22, color: AppColors.brand),
    );
  }
}
