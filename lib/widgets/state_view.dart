import 'package:material_ui/material_ui.dart';

/// Empty or error state. Always scrollable, so a surrounding RefreshIndicator works.
class StateView extends StatelessWidget {
  const StateView(
      {required this.icon, required this.message, this.onRetry, super.key});

  const StateView.error({required this.onRetry, super.key})
      : icon = Icons.cloud_off,
        message = 'Məlumat yüklənmədi';

  final IconData icon;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
              minHeight: constraints.maxHeight, minWidth: constraints.maxWidth),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 56, color: scheme.onSurfaceVariant),
                const SizedBox(height: 12),
                Text(message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 18)),
                if (onRetry != null) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Yenidən cəhd et')),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
