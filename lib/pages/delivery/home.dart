import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import '../../model/userparams.dart';
import '../../util/api.dart';
import '../../widgets/widgets.dart';

class Home extends StatefulWidget {
  const Home(this.companyData, {super.key});

  final CompanyData companyData;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool isLoading = true;
  List<ChartData> listChartData = [];

  Future<void> getOrderReport() async {
    String url_ =
        "${widget.companyData.serverName}LocationPoints/GetOrderReport";

    if (mounted) {
      Response response =
          await API().post_(context, url_, {}, widget.companyData.userToken);
      if (response.statusCode == 200) {
        List listReport = jsonDecode(response.body) as List;
        listReport.map((e) {
          ChartData chartData = ChartData(e['name'], e['order']);
          listChartData.add(chartData);
        }).toList();
      }
    }
    setState(() {
      isLoading = false;
    });
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    getOrderReport();
  }

  @override
  Widget build(BuildContext context) {
    return !isLoading
        ? RefreshIndicator(
            onRefresh: () => getOrderReport(),
            child: Padding(
              padding: const EdgeInsets.all(18.0),
              child: Card(
                child: SizedBox(
                  height: 400,
                  child: Center(
                      child: SfCircularChart(
                          legend: const Legend(
                            isVisible: true,
                            alignment: ChartAlignment.center,
                            position: LegendPosition.bottom,
                          ),
                          title: const ChartTitle(
                              text: 'Cari günə aid məlumatlar',
                              textStyle:
                                  TextStyle(fontWeight: FontWeight.bold)),
                          series: <CircularSeries>[
                        PieSeries<ChartData, String>(
                            animationDuration: 700,
                            dataSource: listChartData,
                            radius: '50%',
                            explode: true,
                            explodeGesture: ActivationMode.singleTap,
                            xValueMapper: (ChartData data, _) => data.x,
                            yValueMapper: (ChartData data, _) => data.y,
                            dataLabelMapper: (ChartData data, _) => data.x,
                            sortingOrder: SortingOrder.descending,
                            legendIconType: LegendIconType.circle,
                            dataLabelSettings: DataLabelSettings(
                              isVisible: true,
                              builder: (dynamic data,
                                  dynamic point,
                                  dynamic series,
                                  int pointIndex,
                                  int seriesIndex) {
                                return Text(
                                  data.x + ' ' + data.y.toString(),
                                  style: const TextStyle(fontSize: 11),
                                );
                              },
                              connectorLineSettings:
                                  const ConnectorLineSettings(
                                      type: ConnectorType.curve),
                              overflowMode: OverflowMode.shift,
                              showZeroValue: false,
                              labelPosition: ChartDataLabelPosition.outside,
                            ))
                      ])),
                ),
              ),
            ),
          )
        : Center(child: Widgets().setLoading('Yenilənilir...'));
  }
}

class ChartData {
  ChartData(this.x, this.y, [this.color]);

  final String x;
  final int y;
  final Color? color;
}
