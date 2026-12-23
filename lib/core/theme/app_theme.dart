import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Dark, gothic MAFIA theme.
///
/// Sprint 2 applies the identity: vintage frames, emblem, and menu
/// styling live in `lib/app/widgets/`. Headings use the platform serif
/// fallback so no font dependency is added yet; a bundled display font
/// can replace it in a later polish pass.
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
        displayMedium: TextStyle(
          fontFamily: 'serif',
          fontSize: 44,
          color: AppColors.white,
        ),
        displaySmall: TextStyle(
          fontFamily: 'serif',
          fontSize: 36,
          color: AppColors.white,
        ),
        headlineMedium: serif,
        titleLarge: serif,
        titleMedium: TextStyle(color: AppColors.white),
        bodyMedium: TextStyle(color: AppColors.white, height: 1.5),
        bodySmall: TextStyle(color: AppColors.white, height: 1.4),
      ),
    );
  }
}
