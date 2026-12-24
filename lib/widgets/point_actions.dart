import 'package:material_ui/material_ui.dart';
import '../model/points.dart';
import '../theme/point_status.dart';
import 'waze_button.dart';

/// The next step for a point, plus navigation while the driver is on the way.
class PointActions extends StatelessWidget {
  const PointActions(
      {required this.point,
      required this.busy,
      required this.onAction,
      super.key});

  final Point point;
  final bool busy;
  final void Function(Point point) onAction;

  @override
  Widget build(BuildContext context) {
    final status = PointStatus.fromCode(point.status);
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: status.actionColor,
                foregroundColor: Colors.white),
            onPressed: busy ? null : () => onAction(point),
            icon: Icon(status.actionIcon),
            label: Text(status.actionLabel),
          ),
        ),
        if (status == PointStatus.onTheWay) ...[
          const SizedBox(width: 8),
          WazeButton(point),
        ],
      ],
    );
  }
}
