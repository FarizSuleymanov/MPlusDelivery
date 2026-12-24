import 'package:material_ui/material_ui.dart';
import '../model/fiche.dart';
import '../theme/app_colors.dart';
import '../util/format.dart';
import 'adaptive_row.dart';
import 'status_badge.dart';

/// One invoice of a client with its actions.
class FicheCard extends StatelessWidget {
  const FicheCard({
    required this.fiche,
    required this.onOpen,
    required this.onDeliverAll,
    required this.onDeliverPart,
    required this.onMove,
    required this.onDelete,
    super.key,
  });

  final Fiche fiche;
  final VoidCallback onOpen;
  final VoidCallback onDeliverAll;
  final VoidCallback onDeliverPart;
  final VoidCallback onMove;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(fiche.title,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                  ),
                  PopupMenuButton<VoidCallback>(
                    tooltip: 'Digər əməliyyatlar',
                    onSelected: (action) => action(),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                          value: onMove,
                          child: const ListTile(
                              leading: Icon(Icons.next_plan_outlined),
                              title: Text('Növbəti günə ötür'))),
                      PopupMenuItem(
                          value: onDelete,
                          child: const ListTile(
                              leading:
                                  Icon(Icons.delete, color: AppColors.danger),
                              title: Text('Sil'))),
                    ],
                  ),
                ],
              ),
              Text(
                  'Məbləğ: ${formatMoney(fiche.total)} · '
                  '${fiche.pointFicheDetails.length} mal',
                  style: TextStyle(color: scheme.onSurfaceVariant)),
              if (fiche.ficheType == 0 || fiche.hasPassedFiche) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (fiche.ficheType == 0)
                      const StatusBadge(
                          label: 'Sifariş',
                          icon: Icons.assignment,
                          color: AppColors.atAddress),
                    if (fiche.hasPassedFiche)
                      const StatusBadge(
                          label: 'Ötürülmüş qaimə',
                          icon: Icons.history,
                          color: AppColors.nextDay),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: AdaptiveRow(
                  children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.done,
                          foregroundColor: Colors.white),
                      onPressed: onDeliverAll,
                      child:
                          const Text('Tam təhvil', textAlign: TextAlign.center),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.onTheWay,
                          foregroundColor: Colors.white),
                      onPressed: onDeliverPart,
                      child: const Text('Natamam təhvil',
                          textAlign: TextAlign.center),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
