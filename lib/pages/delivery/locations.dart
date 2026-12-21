import 'package:material_ui/material_ui.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:mplusdelivery/dialog/alertdialog.dart';
import 'package:mplusdelivery/model/points.dart';
import 'package:mplusdelivery/pages/delivery/pointfiches.dart';
import 'package:mplusdelivery/util/returnmessages.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/services.dart';
import '../../theme/styles.dart';
import '../../util/api_errors.dart';
import '../../util/delivery_refresh.dart';
import '../../util/driver_settings.dart';
import '../../util/geo.dart';
import '../../util/utils.dart';
import '../../widgets/widgets.dart';

class Locations extends StatefulWidget {
  const Locations({super.key});

  @override
  State<Locations> createState() => _LocationsState();
}

class _LocationsState extends State<Locations> {
  bool isLoading = false;
  String labelLoading = 'Yenilənilir...';
  List<Point> listPoints = [];
  int gpsAccurancy = 50;
  bool controlGPS = false, controlAddImages = false;
  int _loadSeq = 0;

  /// Loads the driver's points. [refreshSettings] forces re-reading the server parameters.
  Future<void> getSortedPoints(int operationType,
      {bool refreshSettings = false}) async {
    final driverGuid = Services.auth.session?.userGuid;
    if (driverGuid == null) return; // session ended, the app is going to the login page
    final seq = ++_loadSeq;
    setState(() {
      isLoading = true;
      labelLoading = 'GPS məlumatı alınır...';
    });
    try {
      final position = await Utils()
          .getCurrentLocation(context, accuracyMeters: gpsAccurancy);
      if (!mounted || seq != _loadSeq) return;
      if (position == null) return; // the user has been told; keep the current list

      setState(() {
        labelLoading = 'Yenilənilir...';
      });
      await loadSettings(refresh: refreshSettings);
      if (!mounted || seq != _loadSeq) return;

      final json = await Services.api.post('LocationPoints/GetSortedPoints', {
        'driverGuid': driverGuid,
        'driverLatitude': position.latitude,
        'driverLongitude': position.longitude,
        'operationType': operationType,
      });
      final points = pointsFromJson(json);
      if (!mounted || seq != _loadSeq) return;
      listPoints = points;
    } catch (e) {
      if (!mounted) return;
      reportError(context, e);
    } finally {
      if (mounted && seq == _loadSeq) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Color getStatusColor(int status) {
    switch (status) {
      case 0:
        return Styles.carOnTheWayStatus;
      case 1:
        return Styles.carDeliveredStatus;
      case 2:
        return Styles.carFinishedStatus;
      default:
        return Styles.defaultWidgetForeColor;
    }
  }

  String getStatusText(int status) {
    switch (status) {
      case 0:
        return 'Yola başla';
      case 1:
        return 'Ünvana çatdım';
      case 2:
        return 'Təhvil ver';
      default:
        return '';
    }
  }

  IconData getStatusIcon(int status) {
    switch (status) {
      case 0:
        return Icons.call_made_rounded;
      case 1:
        return Icons.maps_home_work_rounded;
      case 2:
        return Icons.done;
      default:
        return Icons.done;
    }
  }

  Future<bool> checkPermissionOrderRoute() async {
    try {
      final json =
          await Services.api.post('Permissions/CheckPermissionForRouteOrder', {});
      return json is Map && json['result'] != 0;
    } catch (e) {
      reportError(context, e);
      return false;
    }
  }

  Future<void> changePointStatus(Point point) async {
    // Check Permission For Route Order
    if (point.status == 0) {
      final pointFirst =
          listPoints.where((element) => element.status == 0).firstOrNull;
      if (pointFirst != null && pointFirst != point) {
        final permissionOrderRoute = await checkPermissionOrderRoute();
        if (!mounted) return;
        if (!permissionOrderRoute) {
          ReturnMessages(context).showSnackBar(
              'Sıradan kənar gediş üçün səlahiyyətiniz yoxdur!', 0);
          return;
        }
      }
    }

    // Check 1
    final checkStatusOfPointsOnTheWay = listPoints
        .where((element) => element.status == 1 && element != point)
        .toList();

    if (checkStatusOfPointsOnTheWay.isNotEmpty) {
      ReturnMessages(context).showSnackBar('Yola başladılan sifariş var!', 0);
      return;
    }

    //CHeck 2
    final checkStatusOfPointsOnThePoint = listPoints
        .where((element) => element.status == 2 && element != point)
        .toList();

    if (checkStatusOfPointsOnThePoint.isNotEmpty) {
      await ShowAlertDialog().showYesNoDialog(context, 'Xəbərdarlıq',
          'Ünvanında olduğunuz mağaza var! Yenə də əminsinizmi?', () async {
        for (final e in listPoints) {
          if (e != point) e.status = 0; // the acted-on point keeps its status
        }
        await changePointStatusSub(point);
      });
    } else {
      await changePointStatusSub(point);
    }
  }

  Future<void> changePointStatusSub(Point point) async {
    final status = point.status + 1;

    if (status < 3) {
      final resultAPI = await updatePointStatusAPI(point, status);
      if (resultAPI && mounted) {
        point.status = status;
        setState(() {});
      }
    } else {
      await setPointDone(point);
    }
  }

  Future<void> setPointDone(Point point) async {
    if (!mounted) return;
    setState(() {
      isLoading = true;
    });

    var driverIsNearClientLocation = true;
    var gpsAvailable = true;
    if (controlGPS) {
      setState(() {
        labelLoading =
            'Müştəri koordinatı ilə sizin olduğunuz yerin uyğunluğu yoxlanılır';
      });

      final near = await checkDriverIsNearClientsLocation(
          point.clientLatitude, point.clientLongitude);
      gpsAvailable = near != null;
      driverIsNearClientLocation = near ?? false;
    }
    if (!mounted) return;

    setState(() {
      isLoading = false;
    });
    if (driverIsNearClientLocation) {
      final changed = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
              builder: (context) => PointFiches(point, controlAddImages)));
      if (changed == true) DeliveryRefresh.notifyChanged();
    } else if (gpsAvailable) {
      ReturnMessages(context).showSnackBar('Ünvanda deyilsiniz!', 0);
    }
  }

  Future<bool> updatePointStatusAPI(Point point, int status) async {
    final pos = await Utils().getCurrentLocation(context,
        accuracyMeters: gpsAccurancy,
        silent: true,
        timeout: const Duration(seconds: 8));
    try {
      await Services.api.post('LocationPoints/UpdatePointStatus', {
        'sharingHeaderGuid': point.sharingHeaderGuid,
        'clientCode': point.clientCode,
        'status': status,
        if (pos != null) 'latitude': pos.latitude,
        if (pos != null) 'longitude': pos.longitude,
      });
      return true;
    } catch (e) {
      reportError(context, e);
      return false;
    }
  }

  /// null when the GPS position could not be read.
  Future<bool?> checkDriverIsNearClientsLocation(double lat, double long) async {
    final position = await Utils()
        .getCurrentLocation(context, accuracyMeters: gpsAccurancy);
    if (position == null) return null;
    final realGSPAccuracy = calculateDistance(
        position.latitude, position.longitude, lat, long);
    return realGSPAccuracy <= gpsAccurancy;
  }

  Future<void> loadSettings({bool refresh = false}) async {
    try {
      final s = await DriverSettings.instance.get(refresh: refresh);
      gpsAccurancy = s.gpsAccuracy;
      controlGPS = s.gpsControl;
      controlAddImages = s.addImages;
    } catch (e) {
      // Keep the previous/default values; the points request below reports connectivity errors.
      reportError(context, e);
    }
  }

  void _onDeliveryChanged() => getSortedPoints(0);

  @override
  void initState() {
    super.initState();
    DeliveryRefresh.tick.addListener(_onDeliveryChanged);
    getSortedPoints(0);
  }

  @override
  void dispose() {
    DeliveryRefresh.tick.removeListener(_onDeliveryChanged);
    super.dispose();
  }

  Widget getPointCard(Point point, int index) {
    return Slidable(
      key: ValueKey(index),
      closeOnScroll: true,
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        children: [
          SlidableAction(
            autoClose: true,
            borderRadius: BorderRadius.circular(15),
            onPressed: (_) => changePointStatus(point),
            backgroundColor: getStatusColor(point.status),
            foregroundColor: Colors.white,
            icon: getStatusIcon(point.status),
            label: getStatusText(point.status),
          )
        ],
      ),
      child: Card(
        color: point.hasPassedFiche
            ? Styles.scaffoldBackgroundColorLightMode
            : Styles().getCarLineStatusColor(point.status),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      point.clientName,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color:
                              point.status == 0 ? Colors.black : Colors.white),
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    Text(
                      'Məsafə:~ ${point.distance.toString()}km',
                      style: TextStyle(
                          color:
                              point.status == 0 ? Colors.black : Colors.white),
                    )
                  ],
                ),
              ),
            ),
            point.status == 1
                ? IconButton(
                    onPressed: () async {
                      final Uri url = Uri.parse(
                          'https://waze.com/ul?ll=${point.clientLatitude},${point.clientLongitude}&navigate=yes&zoom=17');
                      await launchUrl(url);
                    },
                    icon: Image.asset(
                      'assets/waze.png',
                      height: 50,
                      fit: BoxFit.fill,
                    ),
                  )
                : Container(),
            const SizedBox(
              width: 5,
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return !isLoading
        ? Scaffold(
            floatingActionButton: FloatingActionButton(
              onPressed: () => getSortedPoints(1, refreshSettings: true),
              child: const Icon(Icons.refresh),
            ),
            body: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Container(
                  height: double.infinity,
                  decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(15)),
                  child: RefreshIndicator(
                    onRefresh: () => getSortedPoints(0, refreshSettings: true),
                    child: SlidableAutoCloseBehavior(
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
                    ),
                  )),
            ),
          )
        : Center(child: Widgets().setLoading(labelLoading));
  }
}
