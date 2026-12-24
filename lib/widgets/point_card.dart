import 'package:material_ui/material_ui.dart';
import '../model/points.dart';
import '../theme/app_colors.dart';
import 'status_badge.dart';

/// One client in a delivery list.
class PointCard extends StatelessWidget {
  const PointCard(
      {required this.point,
      required this.badge,
      this.highlight,
      this.footer,
      super.key});

  final Point point;
  final Widget badge;

  /// Border colour of a point the driver is working on.
  final Color? highlight;

  /// Actions under the details.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: highlight == null
            ? BorderSide.none
            : BorderSide(color: highlight!, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(point.clientName,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('Məsafə: ~${point.distance} km',
                style: TextStyle(color: muted)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                badge,
                if (point.hasPassedFiche)
                  const StatusBadge(
                      label: 'Ötürülmüş qaimə',
                      icon: Icons.history,
                      color: AppColors.nextDay),
              ],
            ),
            if (footer != null) ...[
              const SizedBox(height: 12),
              footer!,
            ],
          ],
        ),
      ),
    );
  }
}
