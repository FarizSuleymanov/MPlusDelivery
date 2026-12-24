import 'package:material_ui/material_ui.dart';
import '../widgets/app_bar_parts.dart';
import 'app_colors.dart';

/// The look of MPlus Pro 3, the other app of the company. Light only.
abstract final class AppTheme {
  static final light = _build(
    ColorScheme.fromSeed(seedColor: AppColors.background).copyWith(
      primary: AppColors.brand,
      onPrimary: Colors.white,
      surface: AppColors.background,
      surfaceContainerLow: Colors.white,
    ),
  );

  static ThemeData _build(ColorScheme scheme) {
    final buttonShape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
    const buttonSize = Size(64, 48);
    UnderlineInputBorder border(Color color, [double width = 1]) =>
        UnderlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: color, width: width));

    return ThemeData(
      fontFamily: 'Poppins',
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      actionIconTheme: ActionIconThemeData(
          backButtonIconBuilder: (_) => const SquareIcon(Icons.arrow_back)),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.brand,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        titleTextStyle: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 20,
            fontWeight: FontWeight.w500,
            color: Colors.white),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(20))),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 4,
        shadowColor: Colors.grey.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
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
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.dark,
              minimumSize: buttonSize,
              shape: buttonShape)),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: scheme.primary, foregroundColor: scheme.onPrimary),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.inputFill,
        labelStyle: const TextStyle(color: AppColors.inputLabel),
        prefixIconColor: scheme.primary,
        border: border(AppColors.inputLine),
        enabledBorder: border(AppColors.inputLine),
        focusedBorder: border(scheme.primary, 2),
      ),
      segmentedButtonTheme: const SegmentedButtonThemeData(
          style: ButtonStyle(
              backgroundColor: WidgetStateProperty<Color?>.fromMap({
        WidgetState.selected: AppColors.brand,
        WidgetState.any: Colors.white,
      }))),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedItemColor: scheme.primary,
        unselectedItemColor: AppColors.inputLabel,
      ),
      scrollbarTheme: const ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(AppColors.scrollbar),
        thumbVisibility: WidgetStatePropertyAll(true),
        interactive: true,
      ),
    );
  }
}
