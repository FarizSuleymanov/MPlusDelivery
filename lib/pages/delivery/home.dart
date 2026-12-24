import 'package:material_ui/material_ui.dart';
import '../../core/services.dart';
import '../../model/order_report.dart';
import '../../model/points.dart';
import '../../theme/app_colors.dart';
import '../../theme/point_status.dart';
import '../../widgets/adaptive_row.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/point_actions.dart';
import '../topappbar.dart';
import 'delivery_controller.dart';

class Home extends StatelessWidget {
  const Home(this.controller, {required this.onShowOrders, super.key});

  final DeliveryController controller;
  final VoidCallback onShowOrders;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => RefreshIndicator(
        onRefresh: controller.refresh,
        child: HomeView(
          name: Services.auth.session?.fullName ?? '',
          date: DateTime.now(),
          menu: const AccountMenu(),
          report: controller.report,
          reportFailed: controller.reportFailed,
          nextPoint: controller.nextPoint,
          loadingLabel: controller.isLoading ? controller.labelLoading : null,
          pointsFailed: controller.loadFailed,
          busy: controller.isUpdating,
          onAction: controller.changePointStatus,
          onRetry: controller.refresh,
          onShowOrders: onShowOrders,
        ),
      ),
    );
  }
}

/// The Home screen without its data source.
class HomeView extends StatelessWidget {
  const HomeView({
    required this.name,
    required this.date,
    required this.menu,
    required this.report,
    required this.reportFailed,
    required this.nextPoint,
    required this.loadingLabel,
    required this.pointsFailed,
    required this.busy,
    required this.onAction,
    required this.onRetry,
    required this.onShowOrders,
    super.key,
  });

  final String name;
  final DateTime date;
  final Widget menu;
  final OrderReport? report;
  final bool reportFailed;
  final Point? nextPoint;

  /// Set while the points are loading.
  final String? loadingLabel;
  final bool pointsFailed;
  final bool busy;
  final void Function(Point point) onAction;
  final VoidCallback onRetry;
  final VoidCallback onShowOrders;

  static const _months = [
    'yanvar', 'fevral', 'mart', 'aprel', 'may', 'iyun',
    'iyul', 'avqust', 'sentyabr', 'oktyabr', 'noyabr', 'dekabr' //
  ];
  static const _weekdays = [
    'bazar ertəsi', 'çərşənbə axşamı', 'çərşənbə', 'cümə axşamı', //
    'cümə', 'şənbə', 'bazar'
  ];

  static String formatDate(DateTime d) =>
      '${d.day} ${_months[d.month - 1]}, ${_weekdays[d.weekday - 1]}';

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final r = report;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Salam, $name',
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    Text(formatDate(date), style: TextStyle(color: muted)),
                  ],
                ),
              ),
            ),
            menu,
          ],
        ),
        const SizedBox(height: 12),
        if (r != null) ...[
          _progress(context, r),
          const SizedBox(height: 8),
          _tiles(context, r),
        ] else if (reportFailed)
          _message(context, 'Saylar yüklənmədi', onRetry)
        else
          const Card(
              child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()))),
        const SizedBox(height: 8),
        _next(context),
        const SizedBox(height: 12),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: onShowOrders,
          child: const Text('Bütün sifarişlər'),
        ),
      ],
    );
  }

  Widget _progress(BuildContext context, OrderReport r) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text('Bu gün təhvil verilib',
                      style: TextStyle(color: scheme.onSurfaceVariant)),
                  Text('${r.delivered} / ${r.total}',
                      style: const TextStyle(
                          fontSize: 26, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: r.total == 0 ? 0 : r.delivered / r.total,
              minHeight: 10,
              borderRadius: BorderRadius.circular(5),
              color: AppColors.done,
              backgroundColor: scheme.surfaceContainerHighest,
            ),
          ],
        ),
      ),
    );
  }

  Widget _tiles(BuildContext context, OrderReport r) {
    // One tile for the point being worked on: on the way, or already there.
    final there = r.atAddress > 0 && r.onTheWay == 0;
    return AdaptiveRow(
      spacing: 0,
      children: [
        _tile(context, Icons.schedule, 'Gözləyən', r.waiting),
        _tile(context, there ? Icons.location_on : Icons.local_shipping,
            there ? 'Ünvanda' : 'Yolda', r.onTheWay + r.atAddress),
        _tile(context, Icons.redo, 'Ötürülüb', r.moved),
      ],
    );
  }

  Widget _tile(BuildContext context, IconData icon, String label, int count) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: muted),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: muted)),
            Text('$count',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _message(BuildContext context, String text, VoidCallback? retry) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16)),
            if (retry != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                  onPressed: retry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Yenidən cəhd et')),
            ],
          ],
        ),
      ),
    );
  }

  Widget _next(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (loadingLabel != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 12),
              Text(loadingLabel!, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }
    final point = nextPoint;
    if (point == null) {
      return pointsFailed
          ? _message(context, 'Növbəti ünvan yüklənmədi', onRetry)
          : _message(context, 'Gözləyən sifariş yoxdur', null);
    }
    final status = PointStatus.fromCode(point.status);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                status == PointStatus.waiting
                    ? 'Növbəti ünvan'
                    : 'Növbəti ünvan · ${status.label.toLowerCase()}',
                style: TextStyle(color: scheme.primary)),
            const SizedBox(height: 4),
            Text(point.clientName,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('Məsafə: ~${point.distance} km',
                style: TextStyle(color: scheme.onSurfaceVariant)),
            if (point.hasPassedFiche) ...[
              const SizedBox(height: 8),
              const StatusBadge(
                  label: 'Ötürülmüş qaimə',
                  icon: Icons.history,
                  color: AppColors.nextDay),
            ],
            const SizedBox(height: 12),
            PointActions(point: point, busy: busy, onAction: onAction),
          ],
        ),
      ),
    );
  }
}
