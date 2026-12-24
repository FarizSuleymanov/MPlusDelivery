import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/services.dart';
import '../../dialog/alertdialog.dart';
import '../../model/order_report.dart';
import '../../model/points.dart';
import '../../util/api_errors.dart';
import '../../util/delivery_refresh.dart';
import '../../util/driver_settings.dart';
import '../../util/geo.dart';
import '../../util/returnmessages.dart';
import '../../util/utils.dart';
import 'pointfiches.dart';

/// Today's points and counts, shared by Home and Orders so both show the same data
/// and change a status through the same checks.
///
/// [context] is the delivery shell, which outlives both tabs; dialogs, snackbars and
/// navigation go through it.
class DeliveryController extends ChangeNotifier {
  DeliveryController(this.context) {
    DeliveryRefresh.tick.addListener(_onDeliveryChanged);
  }

  final BuildContext context;

  bool isLoading = true;
  bool loadFailed = false;
  String labelLoading = 'Yenilənir...';
  List<Point> listPoints = [];

  /// Where the driver was at the last load (shown on the map).
  LatLng? driverPosition;

  /// null until the first successful load.
  OrderReport? report;
  bool reportFailed = false;

  /// A status change is running; further ones are ignored until it ends.
  bool isUpdating = false;

  int gpsAccurancy = 50;
  bool controlGPS = false, controlAddImages = false;
  int _loadSeq = 0;
  bool _disposed = false;

  bool get _alive => !_disposed && context.mounted;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  int get waitingCount => listPoints.where((p) => p.status == 0).length;

  /// The point the driver is working on, else the first waiting one.
  Point? get nextPoint =>
      listPoints.where((p) => p.status == 2).firstOrNull ??
      listPoints.where((p) => p.status == 1).firstOrNull ??
      listPoints.where((p) => p.status == 0).firstOrNull;

  Future<void> refresh() => Future.wait([
        loadReport(),
        getSortedPoints(0, refreshSettings: true),
      ]);

  Future<void> loadReport() async {
    try {
      final json = await Services.api.post('LocationPoints/GetOrderReport', {});
      if (!_alive) return;
      report = OrderReport.fromJson(json);
      reportFailed = false;
    } catch (e) {
      if (!_alive) return;
      reportFailed = true;
      reportError(context, e);
    }
    _changed();
  }

  /// Loads the driver's points. [refreshSettings] forces re-reading the server parameters.
  Future<void> getSortedPoints(int operationType,
      {bool refreshSettings = false}) async {
    final driverGuid = Services.auth.session?.userGuid;
    if (driverGuid == null)
      return; // session ended, the app is going to the login page
    final seq = ++_loadSeq;
    isLoading = true;
    labelLoading = 'GPS məlumatı alınır...';
    _changed();
    try {
      final position = await Utils()
          .getCurrentLocation(context, accuracyMeters: gpsAccurancy);
      if (!_alive || seq != _loadSeq) return;
      if (position == null) {
        loadFailed = true;
        return; // the user has been told; keep the current list
      }

      driverPosition = LatLng(position.latitude, position.longitude);
      labelLoading = 'Yenilənir...';
      _changed();
      await loadSettings(refresh: refreshSettings);
      if (!_alive || seq != _loadSeq) return;

      final json = await Services.api.post('LocationPoints/GetSortedPoints', {
        'driverGuid': driverGuid,
        'driverLatitude': position.latitude,
        'driverLongitude': position.longitude,
        'operationType': operationType,
      });
      final points = pointsFromJson(json);
      if (!_alive || seq != _loadSeq) return;
      listPoints = points;
      loadFailed = false;
    } catch (e) {
      if (!_alive) return;
      loadFailed = true;
      reportError(context, e);
    } finally {
      if (_alive && seq == _loadSeq) {
        isLoading = false;
        _changed();
      }
    }
  }

  Future<void> changePointStatus(Point point) async {
    if (isUpdating) return;
    isUpdating = true;
    _changed();
    try {
      await _changePointStatus(point);
    } finally {
      isUpdating = false;
      _changed();
    }
  }

  Future<bool> checkPermissionOrderRoute() async {
    try {
      final json = await Services.api
          .post('Permissions/CheckPermissionForRouteOrder', {});
      return json is Map && json['result'] != 0;
    } catch (e) {
      reportError(context, e);
      return false;
    }
  }

  Future<void> _changePointStatus(Point point) async {
    // Check Permission For Route Order
    if (point.status == 0) {
      final pointFirst =
          listPoints.where((element) => element.status == 0).firstOrNull;
      if (pointFirst != null && pointFirst != point) {
        final permissionOrderRoute = await checkPermissionOrderRoute();
        if (!_alive) return;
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
      ReturnMessages(context)
          .showSnackBar('Artıq yola çıxdığınız mağaza var!', 0);
      return;
    }

    //CHeck 2
    final checkStatusOfPointsOnThePoint = listPoints
        .where((element) => element.status == 2 && element != point)
        .toList();

    if (checkStatusOfPointsOnThePoint.isNotEmpty) {
      await ShowAlertDialog().showYesNoDialog(context, 'Təsdiq',
          'Ünvanında olduğunuz başqa mağaza var. Davam edilsin?', () async {
        for (final e in listPoints) {
          if (e != point) e.status = 0; // the acted-on point keeps its status
        }
        await changePointStatusSub(point);
      }, yes: 'Davam et', no: 'Ləğv et');
    } else {
      await changePointStatusSub(point);
    }
  }

  Future<void> changePointStatusSub(Point point) async {
    final status = point.status + 1;

    if (status < 3) {
      final resultAPI = await updatePointStatusAPI(point, status);
      if (resultAPI && _alive) {
        point.status = status;
        _changed();
        await loadReport(); // the counts on Home follow the status
      }
    } else {
      await setPointDone(point);
    }
  }

  Future<void> setPointDone(Point point) async {
    if (!_alive) return;
    isLoading = true;
    _changed();

    var driverIsNearClientLocation = true;
    var gpsAvailable = true;
    if (controlGPS) {
      labelLoading =
          'Müştəri koordinatı ilə sizin olduğunuz yerin uyğunluğu yoxlanılır';
      _changed();

      final near = await checkDriverIsNearClientsLocation(
          point.clientLatitude, point.clientLongitude);
      gpsAvailable = near != null;
      driverIsNearClientLocation = near ?? false;
    }
    if (!_alive) return;

    isLoading = false;
    _changed();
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
  Future<bool?> checkDriverIsNearClientsLocation(
      double lat, double long) async {
    final position =
        await Utils().getCurrentLocation(context, accuracyMeters: gpsAccurancy);
    if (position == null) return null;
    final realGSPAccuracy =
        calculateDistance(position.latitude, position.longitude, lat, long);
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

  void _onDeliveryChanged() {
    loadReport();
    getSortedPoints(0);
  }

  @override
  void dispose() {
    _disposed = true;
    DeliveryRefresh.tick.removeListener(_onDeliveryChanged);
    super.dispose();
  }
}
