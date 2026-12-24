import 'package:material_ui/material_ui.dart';

/// Equal-width children side by side; stacked when the width is too small for
/// the current font size.
class AdaptiveRow extends StatelessWidget {
  const AdaptiveRow({required this.children, this.spacing = 8, super.key});

  final List<Widget> children;
  final double spacing;

  /// Width needed per unit of text scale to stay in one row.
  static const _minWidth = 240.0;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < _minWidth * scale) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: spacing,
          children: children,
        );
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: spacing,
          children: [for (final child in children) Expanded(child: child)],
        ),
      );
    });
  }
}
