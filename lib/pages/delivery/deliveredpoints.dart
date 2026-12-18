import 'package:http/http.dart';
import 'package:mplusdelivery/model/points.dart';
import 'package:material_ui/material_ui.dart';
import '../../model/userparams.dart';
import '../../util/api.dart';
import '../../widgets/widgets.dart';

class DeliveredPoints extends StatefulWidget {
  const DeliveredPoints(this.companyData,{super.key});
  final CompanyData companyData;
  @override
  State<DeliveredPoints> createState() => _DeliveredPointsState();
}

class _DeliveredPointsState extends State<DeliveredPoints> {
  bool isLoading = true;
  List<Point> listPoints = [];


  Future<void> getLocations() async {


    Map body = {
      "driverGuid": widget.companyData.userUID,
    };

    String url_ =
        "${widget.companyData.serverName}LocationPoints/GetDeliveredPoints";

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

  @override
  void initState() {
    super.initState();
    getLocations();
  }

  Widget getPointCard(Point point, int index) {
    return  Card(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: SizedBox(
            height: 40,
            child: Text(
              point.clientName,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold),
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
