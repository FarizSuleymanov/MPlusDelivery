import 'package:material_ui/material_ui.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import '../../core/services.dart';
import '../../util/api_errors.dart';
import '../../util/delivery_refresh.dart';
import '../../widgets/widgets.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool isLoading = true;
  List<ChartData> listChartData = [];

  Future<void> getOrderReport() async {
    try {
      final json = await Services.api.post('LocationPoints/GetOrderReport', {});
      final data = <ChartData>[];
      if (json is List) {
        for (final e in json) {
          data.add(ChartData(e['name'] as String, (e['order'] as num).toInt()));
        }
      }
      if (!mounted) return;
      listChartData = data;
    } catch (e) {
      reportError(context, e);
    }
    if (!mounted) return;
    setState(() {
      isLoading = false;
    });
  }

  void _onRefresh() => getOrderReport();

  @override
  void initState() {
    super.initState();
    DeliveryRefresh.tick.addListener(_onRefresh);
    getOrderReport();
  }

  @override
  void dispose() {
    DeliveryRefresh.tick.removeListener(_onRefresh);
    super.dispose();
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
