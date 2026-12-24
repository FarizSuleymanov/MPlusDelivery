import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

/// Status of a point in the active list (`Point.status`).
/// Not the report numbering of `fn_getOrderReport`, which has more values.
enum PointStatus {
  waiting('Gözləyir', Icons.schedule, null, 'Yola başla',
      Icons.call_made_rounded, AppColors.onTheWay),
  onTheWay('Yoldasınız', Icons.local_shipping, AppColors.onTheWay,
      'Ünvana çatdım', Icons.maps_home_work_rounded, AppColors.atAddress),
  atAddress('Ünvandasınız', Icons.location_on, AppColors.atAddress,
      'Təhvil ver', Icons.done, AppColors.done);

  const PointStatus(this.label, this.icon, this.color, this.actionLabel,
      this.actionIcon, this.actionColor);

  final String label;
  final IconData icon;

  /// null: neutral, taken from the theme.
  final Color? color;

  /// The next step the driver can take, shown on the swipe button.
  final String actionLabel;
  final IconData actionIcon;
  final Color actionColor;

  static PointStatus fromCode(int code) => switch (code) {
        <= 0 => waiting,
        1 => onTheWay,
        _ => atAddress,
      };
}
