import '../../widgets/app_bar_parts.dart';
import '../../widgets/app_background.dart';
import 'package:material_ui/material_ui.dart';
import '../topappbar.dart';
import 'deliveredpoints.dart';
import 'delivery_controller.dart';
import 'home.dart';
import 'locations.dart';

/// Driver shell: three tabs. Tabs are kept alive so they do not reload on every switch.
class Delivery extends StatefulWidget {
  const Delivery({super.key});

  @override
  State<Delivery> createState() => _DeliveryState();
}

class _DeliveryState extends State<Delivery> {
  static const _titles = ['Ana səhifə', 'Sifarişlər', 'Çatdırılmışlar'];
  int currentPageIndex = 0;
  final _visited = <int>{0}; // tabs are created on first visit, then kept alive
  late final DeliveryController controller = DeliveryController(context);

  @override
  void initState() {
    super.initState();
    // After the first frame: loading may show a snackbar.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.refresh();
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _select(int index) => setState(() {
        currentPageIndex = index;
        _visited.add(index);
      });

  @override
  Widget build(BuildContext context) {
    return AppBackground(
        child: Scaffold(
      backgroundColor: Colors.transparent,
      // Home has its own greeting and account menu.
      appBar: currentPageIndex == 0
          ? null
          : AppBar(
              title: AppTitle(_titles[currentPageIndex]),
              actions: const [AccountMenu()],
            ),
      bottomNavigationBar: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: BottomNavigationBar(
            currentIndex: currentPageIndex,
            onTap: _select,
            items: <BottomNavigationBarItem>[
              const BottomNavigationBarItem(
                  icon: Icon(Icons.home), label: 'Ana səhifə'),
              BottomNavigationBarItem(
                  icon: Badge(
                    isLabelVisible: controller.waitingCount > 0,
                    label: Text('${controller.waitingCount}'),
                    child: const Icon(Icons.local_shipping),
                  ),
                  label: _titles[1]),
              BottomNavigationBarItem(
                  icon: const Icon(Icons.check_circle), label: _titles[2]),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: IndexedStack(
          index: currentPageIndex,
          children: [
            Home(controller, onShowOrders: () => _select(1)),
            _visited.contains(1)
                ? Locations(controller)
                : const SizedBox.shrink(),
            _visited.contains(2)
                ? const DeliveredPoints()
                : const SizedBox.shrink(),
          ],
        ),
      ),
    ));
  }
}
