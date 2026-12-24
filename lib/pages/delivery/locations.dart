import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:material_ui/material_ui.dart';
import '../../model/points.dart';
import '../../theme/point_status.dart';
import '../../widgets/point_card.dart';
import '../../widgets/points_map.dart';
import '../../widgets/state_view.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/waze_button.dart';
import '../../widgets/map_point_sheet.dart';
import '../../widgets/point_actions.dart';
import '../../widgets/widgets.dart';
import 'delivery_controller.dart';

class Locations extends StatefulWidget {
  const Locations(this.controller, {super.key});

  final DeliveryController controller;

  @override
  State<Locations> createState() => _LocationsState();
}

class _LocationsState extends State<Locations> {
  bool showMap = false;

  DeliveryController get controller => widget.controller;

  Future<void> _openPoint(Point point) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheet) => MapPointSheet(
          point: point,
          busy: controller.isUpdating,
          onWaze: () {
            Navigator.pop(sheet);
            openWaze(point); // navigation only, the status stays
          },
          onAction: () {
            Navigator.pop(sheet);
            controller.changePointStatus(point);
          },
        ),
      );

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

  Widget _switch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
                value: false, icon: Icon(Icons.list), label: Text('Siyahı')),
            ButtonSegment(
                value: true, icon: Icon(Icons.map), label: Text('Xəritə')),
          ],
          selected: {showMap},
          onSelectionChanged: (value) => setState(() => showMap = value.first),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => !controller.isLoading
          ? Scaffold(
              backgroundColor: Colors.transparent,
              floatingActionButton: FloatingActionButton(
                onPressed: () =>
                    controller.getSortedPoints(1, refreshSettings: true),
                child: const Icon(Icons.refresh),
              ),
              body: Column(
                children: [
                  _switch(),
                  Expanded(
                    child: showMap
                        // No pull-to-refresh: dragging moves the map.
                        ? PointsMap(
                            points: controller.listPoints,
                            driver: controller.driverPosition,
                            onTapPoint: _openPoint,
                          )
                        : RefreshIndicator(
                            onRefresh: () => controller.getSortedPoints(0,
                                refreshSettings: true),
                            child: _list(),
                          ),
                  ),
                ],
              ),
            )
          : Center(child: Widgets().setLoading(controller.labelLoading)),
    );
  }
}
