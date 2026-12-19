import 'package:material_ui/material_ui.dart';
import 'package:mplusdelivery/pages/delivery/deliveredpoints.dart';
import 'package:mplusdelivery/pages/delivery/locations.dart';
import 'package:mplusdelivery/theme/styles.dart';
import '../topappbar.dart';
import 'home.dart';

/// Driver shell: top bar + three tabs. Tabs are kept alive so they do not reload on every switch.
class Delivery extends StatefulWidget {
  const Delivery({super.key});

  @override
  State<Delivery> createState() => _DeliveryState();
}

class _DeliveryState extends State<Delivery> {
  int currentPageIndex = 0;
  final _visited = <int>{0}; // tabs are created on first visit, then kept alive

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const TopAppBar(),
        leadingWidth: double.infinity,
      ),
      bottomNavigationBar: BottomNavigationBar(
        selectedItemColor: Styles.defaultWidgetForeColor,
        currentIndex: currentPageIndex,
        onTap: (index) => setState(() {
          currentPageIndex = index;
          _visited.add(index);
        }),
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Ana səhifə'),
          BottomNavigationBarItem(
              icon: Icon(Icons.location_on_rounded), label: 'Sifarişlər'),
          BottomNavigationBarItem(
              icon: Icon(Icons.location_off_sharp), label: 'Çatdırılmışlar'),
        ],
      ),
      body: IndexedStack(
        index: currentPageIndex,
        children: [
          _visited.contains(0) ? const Home() : const SizedBox.shrink(),
          _visited.contains(1) ? const Locations() : const SizedBox.shrink(),
          _visited.contains(2)
              ? const DeliveredPoints()
              : const SizedBox.shrink(),
        ],
      ),
    );
  }
}
