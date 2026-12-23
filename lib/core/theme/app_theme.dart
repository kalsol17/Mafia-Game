import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Dark, gothic MAFIA theme.
///
/// Sprint 1 establishes tokens and typography direction only. Decorative
/// vintage borders and role artwork are Sprint 2 / later polish. Headings
/// use the platform serif fallback so no font dependency is added yet.
abstract final class AppTheme {
  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.crimson,
      secondary: AppColors.darkRed,
      surface: AppColors.background,
      onPrimary: AppColors.white,
      onSecondary: AppColors.white,
      onSurface: AppColors.white,
    );

    const serif = TextStyle(fontFamily: 'serif', color: AppColors.white);

    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: const TextTheme(
        displayMedium: serif,
        headlineMedium: serif,
        titleLarge: serif,
        titleMedium: TextStyle(color: AppColors.white),
        bodyMedium: TextStyle(color: AppColors.white, height: 1.5),
      ),
    );
  }
}
