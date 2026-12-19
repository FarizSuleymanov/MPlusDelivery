import 'package:mplusdelivery/model/points.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/services.dart';
import '../../util/api_errors.dart';
import '../../util/delivery_refresh.dart';
import '../../widgets/widgets.dart';

class DeliveredPoints extends StatefulWidget {
  const DeliveredPoints({super.key});

  @override
  State<DeliveredPoints> createState() => _DeliveredPointsState();
}

class _DeliveredPointsState extends State<DeliveredPoints> {
  bool isLoading = true;
  List<Point> listPoints = [];

  Future<void> getLocations() async {
    final driverGuid = Services.auth.session?.userGuid;
    if (driverGuid == null) return; // session ended, the app is going to the login page
    try {
      final json = await Services.api
          .post('LocationPoints/GetDeliveredPoints', {'driverGuid': driverGuid});
      final points = pointsFromJson(json);
      if (!mounted) return;
      listPoints = points;
    } catch (e) {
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

  Widget getPointCard(Point point, int index) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: SizedBox(
          height: 40,
          child: Text(
            point.clientName,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return !isLoading
        ? Padding(
            padding: const EdgeInsets.all(8.0),
            child: Container(
                height: double.infinity,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(15)),
                child: RefreshIndicator(
                  onRefresh: () => getLocations(),
                  child: ListView.builder(
                    padding: const EdgeInsets.only(right: 10),
                    scrollDirection: Axis.vertical,
                    itemCount: listPoints.length,
                    itemBuilder: (BuildContext context, int index) {
                      return Container(
                        key: Key('$index'),
                        child: getPointCard(listPoints[index], index),
                      );
                    },
                  ),
                )),
          )
        : Center(child: Widgets().setLoading('Yenilənilir...'));
  }
}
