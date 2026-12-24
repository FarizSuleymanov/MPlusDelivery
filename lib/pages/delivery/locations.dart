import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:material_ui/material_ui.dart';
import '../../model/points.dart';
import '../../theme/point_status.dart';
import '../../widgets/point_card.dart';
import '../../widgets/state_view.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/point_actions.dart';
import '../../widgets/widgets.dart';
import 'delivery_controller.dart';

class Locations extends StatelessWidget {
  const Locations(this.controller, {super.key});

  final DeliveryController controller;

  Widget getPointCard(BuildContext context, Point point, int index) {
    final status = PointStatus.fromCode(point.status);
    final scheme = Theme.of(context).colorScheme;
    return Slidable(
      key: ValueKey(index),
      closeOnScroll: true,
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        children: [
          SlidableAction(
            autoClose: true,
            borderRadius: BorderRadius.circular(15),
            onPressed: (_) => controller.changePointStatus(point),
            backgroundColor: status.actionColor,
            foregroundColor: Colors.white,
            icon: status.actionIcon,
            label: status.actionLabel,
          )
        ],
      ),
      child: PointCard(
        point: point,
        highlight: status.color,
        badge: StatusBadge(
          label: status.label,
          icon: status.icon,
          color: status.color ?? scheme.surfaceContainerHighest,
          foreground: status.color == null ? scheme.onSurface : Colors.white,
        ),
        footer: PointActions(
            point: point,
            busy: controller.isUpdating,
            onAction: controller.changePointStatus),
      ),
    );
  }

  Widget _list() {
    if (controller.listPoints.isEmpty) {
      return controller.loadFailed
          ? StateView.error(
              onRetry: () =>
                  controller.getSortedPoints(0, refreshSettings: true))
          : const StateView(
              icon: Icons.inbox_outlined, message: 'Sifariş yoxdur');
    }
    return SlidableAutoCloseBehavior(
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        // Room for the refresh button under the last card.
        padding: const EdgeInsets.fromLTRB(8, 8, 12, 88),
        itemCount: controller.listPoints.length,
        itemBuilder: (context, index) =>
            getPointCard(context, controller.listPoints[index], index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => !controller.isLoading
          ? Scaffold(
              floatingActionButton: FloatingActionButton(
                onPressed: () =>
                    controller.getSortedPoints(1, refreshSettings: true),
                child: const Icon(Icons.refresh),
              ),
              body: RefreshIndicator(
                onRefresh: () =>
                    controller.getSortedPoints(0, refreshSettings: true),
                child: _list(),
              ),
            )
          : Center(child: Widgets().setLoading(controller.labelLoading)),
    );
  }
}
