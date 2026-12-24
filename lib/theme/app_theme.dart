import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

abstract final class AppTheme {
  static final light = _build(
    ColorScheme.fromSeed(seedColor: AppColors.brand).copyWith(
      primary: const Color(0xff006d72),
      onPrimary: Colors.white,
      surface: const Color(0xffe8f4f4),
      surfaceContainerLow: Colors.white,
    ),
  );

  static final dark = _build(
    ColorScheme.fromSeed(
            seedColor: AppColors.brand, brightness: Brightness.dark)
        .copyWith(
      primary: const Color(0xff4dd5d8),
      onPrimary: const Color(0xff00363a),
      surface: const Color(0xff071a1b),
      surfaceContainerLow: const Color(0xff10292b),
    ),
  );

  static ThemeData _build(ColorScheme scheme) {
    final buttonShape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    const buttonSize = Size(64, 48);
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: color, width: width));

    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
          surfaceTintColor: Colors.transparent),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              minimumSize: buttonSize,
              shape: buttonShape)),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              minimumSize: buttonSize, shape: buttonShape)),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: scheme.primary, foregroundColor: scheme.onPrimary),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        prefixIconColor: scheme.primary,
        border: border(scheme.outlineVariant),
        enabledBorder: border(scheme.outlineVariant),
        focusedBorder: border(scheme.primary, 2),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedItemColor: scheme.primary,
        unselectedItemColor: scheme.onSurfaceVariant,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor:
            WidgetStatePropertyAll(scheme.primary.withValues(alpha: 0.6)),
        thumbVisibility: const WidgetStatePropertyAll(true),
        interactive: true,
      ),
    );
  }
}
