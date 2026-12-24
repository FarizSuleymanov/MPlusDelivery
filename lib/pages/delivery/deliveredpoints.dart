import 'package:mplusdelivery/model/points.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/services.dart';
import '../../util/api_errors.dart';
import '../../util/delivery_refresh.dart';
import '../../theme/app_colors.dart';
import '../../widgets/point_card.dart';
import '../../widgets/state_view.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/widgets.dart';

class DeliveredPoints extends StatefulWidget {
  const DeliveredPoints({super.key});

  @override
  State<DeliveredPoints> createState() => _DeliveredPointsState();
}

class _DeliveredPointsState extends State<DeliveredPoints> {
  bool isLoading = true;
  bool loadFailed = false;
  List<Point> listPoints = [];

  Future<void> getLocations() async {
    final driverGuid = Services.auth.session?.userGuid;
    if (driverGuid == null)
      return; // session ended, the app is going to the login page
    try {
      final json = await Services.api.post(
          'LocationPoints/GetDeliveredPoints', {'driverGuid': driverGuid});
      final points = pointsFromJson(json);
      if (!mounted) return;
      listPoints = points;
      loadFailed = false;
    } catch (e) {
      loadFailed = true;
      reportError(context, e);
    }
    if (!mounted) return;
    setState(() {
      isLoading = false;
    });
  }

  void _onRefresh() => getLocations();

  @override
  void initState() {
    super.initState();
    DeliveryRefresh.tick.addListener(_onRefresh);
    getLocations();
  }

  @override
  void dispose() {
    DeliveryRefresh.tick.removeListener(_onRefresh);
    super.dispose();
  }

  Widget _list() {
    if (listPoints.isEmpty) {
      return loadFailed
          ? StateView.error(onRetry: getLocations)
          : const StateView(
              icon: Icons.inbox_outlined,
              message: 'Hələ çatdırılmış sifariş yoxdur');
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(8),
      itemCount: listPoints.length + 1,
      itemBuilder: (context, index) => index == 0
          ? Padding(
              padding: const EdgeInsets.all(8),
              child: Text('Bu gün ${listPoints.length} mağaza',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            )
          : PointCard(
              point: listPoints[index - 1],
              badge: const StatusBadge(
                  label: 'Təhvil verilib',
                  icon: Icons.done_all,
                  color: AppColors.done),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return !isLoading
        ? RefreshIndicator(onRefresh: () => getLocations(), child: _list())
        : Center(child: Widgets().setLoading('Yenilənir...'));
  }
}
