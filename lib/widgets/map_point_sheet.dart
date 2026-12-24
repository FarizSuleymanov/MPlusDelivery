import 'package:material_ui/material_ui.dart';
import '../model/points.dart';
import '../theme/point_status.dart';
import 'point_card.dart';
import 'status_badge.dart';

/// What a tap on a map pin shows: the client, navigation and the next step.
class MapPointSheet extends StatelessWidget {
  const MapPointSheet({
    required this.point,
    required this.busy,
    required this.onWaze,
    required this.onAction,
    super.key,
  });

  final Point point;
  final bool busy;
  final VoidCallback onWaze;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final status = PointStatus.fromCode(point.status);
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(8),
        child: PointCard(
          point: point,
          badge: StatusBadge(
            label: status.label,
            icon: status.icon,
            color: status.color ?? scheme.surfaceContainerHighest,
            foreground: status.color == null ? scheme.onSurface : Colors.white,
          ),
          footer: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: onWaze,
                icon: const Icon(Icons.navigation),
                label: const Text('Waze ilə get'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style:
                    OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
                onPressed: busy ? null : onAction,
                icon: Icon(status.actionIcon),
                label: Text(status.actionLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
