import 'dart:convert';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart';
import 'package:mplusdelivery/dialog/alertdialog.dart';
import 'package:mplusdelivery/model/points.dart';
import 'package:mplusdelivery/model/userparams.dart';
import 'package:mplusdelivery/pages/delivery/pointfiches.dart';
import 'package:mplusdelivery/util/returnmessages.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../theme/styles.dart';
import '../../util/api.dart';
import '../../util/utils.dart';
import '../../widgets/widgets.dart';

class Locations extends StatefulWidget {
  const Locations(this.companyData, {super.key});

  final CompanyData companyData;

  @override
  State<Locations> createState() => _LocationsState();
}

class _LocationsState extends State<Locations> {
  bool isLoading = false;
  String labelLoading = 'Yenilənilir...';
  List<Point> listPoints = [];
  int gpsAccurancy = 50;
  bool controlGPS = false, controlAddImages = false;

  Position positionDriver = Position(
      longitude: 0,
      latitude: 0,
      timestamp: DateTime.now(),
      accuracy: 0,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0);

  Future<void> getSortedPoints(int operationType) async {
    setState(() {
      isLoading = true;
      labelLoading = 'GPS məlumatı alınır...';
    });
    positionDriver = await Utils().getCurrentLocation(context);

    setState(() {
      labelLoading = 'Yenilənilir...';
    });
    await getParametersFromSettings();

    Map body = {
      "driverGuid": widget.companyData.userUID,
      "driverLatitude": positionDriver.latitude,
      "driverLongitude": positionDriver.longitude,
      "operationType": operationType,
    };

    String url_ =
        "${widget.companyData.serverName}LocationPoints/GetSortedPoints";

    if (mounted) {
      Response response =
          await API().post_(context, url_, body, widget.companyData.userToken);
      if (response.statusCode == 200) {
        listPoints = pointsFromJson(response.body);
      }
    }
    setState(() {
      isLoading = false;
    });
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
    bool result = false;
    String url_ =
        "${widget.companyData.serverName}Permissions/CheckPermissionForRouteOrder";
    Response response =
        await API().post_(context, url_, {}, widget.companyData.userToken);
    if (response.statusCode == 200) {
      var result_ = jsonDecode(response.body);
      result = result_["result"] == 0 ? false : true;
    }
    return result;
  }

  changePointStatus(Point point, int index) async {
    // Check Permission For Route Order
    if (point.status == 0) {
      Point pointFirst =
          listPoints.where((element) => element.status == 0).first;
      if (pointFirst != point) {
        bool permissionOrderRoute = await checkPermissionOrderRoute();
        if (!permissionOrderRoute) {
          return ReturnMessages(context).showSnackBar(
               'Sıradan kənar gediş üçün səlahiyyətiniz yoxdur!', 0);
        }
      }
    }

    // Check 1
    List<Point> checkStatusOfPointsOnTheWay = listPoints
        .where((element) => element.status == 1 && element != point)
        .toList();

    if (checkStatusOfPointsOnTheWay.isNotEmpty) {
      return ReturnMessages(context)
          .showSnackBar( 'Yola başladılan sifariş var!', 0);
    }

    //CHeck 2
    List<Point> checkStatusOfPointsOnThePoint = listPoints
        .where((element) => element.status == 2 && element != point)
        .toList();

    if (checkStatusOfPointsOnThePoint.isNotEmpty) {
      await ShowAlertDialog().showYesNoDialog(context, 'Xəbərdarlıq',
          'Ünvanında olduğunuz mağaza var! Yenə də əminsinizmi?', () async {
        listPoints.map((e) => e.status = 0).toString();
        await changePointStatusSub(point, index);
      });
    } else {
      changePointStatusSub(point, index);
    }
  }

  changePointStatusSub(Point point, int index) async {
    int status = point.status + 1;

    bool resultAPI = false;

    if (status < 3) {
      resultAPI = await updatePointStatusAPI(point, status);
      if (resultAPI) {
        listPoints[index].status = status;
        setState(() {});
      } else {
        return;
      }
    } else {
      await setPointDone(point);
    }
  }

  setPointDone(Point point) async {
    bool driverIsNearClientLocation = true;
    setState(() {
      isLoading = true;
    });

    if (controlGPS) {
      setState(() {
        labelLoading =
            'Müştəri koordinatı ilə sizin olduğunuz yerin uyğunluğu yoxlanılır';
      });

      driverIsNearClientLocation = await checkDriverIsNearClientsLocation(
          point.clientLatitude, point.clientLongitude);
    }

    if (driverIsNearClientLocation && mounted) {
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) =>
                  PointFiches(widget.companyData, point, controlAddImages)));
    } else if (mounted) {
      ReturnMessages(context).showSnackBar( 'Ünvanda deyilsiniz!', 0);
    }
    setState(() {
      isLoading = false;
    });
  }

  Future<bool> updatePointStatusAPI(Point point, int status) async {
    bool result = false;
    String url_ =
        "${widget.companyData.serverName}LocationPoints/UpdatePointStatus";
    Map body = {
      "sharingHeaderGuid": point.sharingHeaderGuid,
      "clientCode": point.clientCode,
      "status": status
    };
    if (mounted) {
      Response response =
          await API().post_(context, url_, body, widget.companyData.userToken);
      if (response.statusCode == 200) {
        result = true;
      }
    }
    return result;
  }

  Future<bool> checkDriverIsNearClientsLocation(double lat, double long) async {
    if (mounted) positionDriver = await Utils().getCurrentLocation(context);
    double realGSPAccuracy = calculateDistance(
        positionDriver.latitude, positionDriver.longitude, lat, long);
    return realGSPAccuracy > gpsAccurancy ? false : true;
  }

  double calculateDistance(lat1, lon1, lat2, lon2) {
    var p = 0.017453292519943295;
    var c = cos;
    var a = 0.5 -
        c((lat2 - lat1) * p) / 2 +
        c(lat1 * p) * c(lat2 * p) * (1 - c((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a)) * 1000;
  }

  getParametersFromSettings() async {
    String url_ = "${widget.companyData.serverName}Settings/GetParameters";
    Response response =
        await API().post_(context, url_, {}, widget.companyData.userToken);
    if (response.statusCode == 200) {
      List list = jsonDecode(response.body) as List;
      list.map((e) {
        switch (e['name']) {
          case 'GPSAccuracy':
            gpsAccurancy = int.parse(e['value']);
          case 'GPSControl':
            controlGPS = e['value'] == '0' ? false : true;
          case 'AddImages':
            controlAddImages = e['value'] == '0' ? false : true;
        }
      }).toList();
    }
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    getSortedPoints(0);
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
            onPressed: (_) => changePointStatus(point, index),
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
              onPressed: () => getSortedPoints(1),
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
                    onRefresh: () => getSortedPoints(0),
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

// changePointOrder(int oldIndex, int newIndex) async {
//   setState(() {
//     isLoading = true;
//   });
//   if (newIndex > oldIndex) {
//     newIndex = newIndex - 1;
//   }
//   int firstOrderNumber = listPoints.first.orderNumber;
//
//   final points = listPoints.removeAt(oldIndex);
//   listPoints.insert(newIndex, points);
//
//   for (int i = firstOrderNumber;
//       i < listPoints.length - firstOrderNumber;
//       i++) {
//     listPoints[i - firstOrderNumber].orderNumber = i;
//   }
//
//   String url_ = "${widget.companyData.serverName}LocationPoints/GetDistance";
//
//   Map body = {
//     "driverLatitude": positionDriver.latitude,
//     "driverLongitude": positionDriver.longitude,
//     "points": listPoints,
//   };
//   if (mounted) {
//     Response response =
//         await API().post_(context, url_, body, widget.companyData.userToken);
//     if (response.statusCode == 200) {
//       listPoints = pointsFromJson(response.body);
//     }
//   }
//   setState(() {
//     isLoading = false;
//   });
// }
