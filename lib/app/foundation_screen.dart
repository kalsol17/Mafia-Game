import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// Clearly-labelled Sprint 1 placeholder screen.
///
/// This is not the home screen and contains no fake actions. Sprint 2
/// replaces it with the splash/home experience and visual identity.
class FoundationScreen extends StatelessWidget {
  const FoundationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.darkRed),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'MAFIA',
                    style: textTheme.displayMedium?.copyWith(
                      color: AppColors.white,
                      letterSpacing: 8,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Container(width: 48, height: 1, color: AppColors.crimson),
                  const SizedBox(height: 16),
                  Text(
                    'Sprint 1 — Foundation',
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.crimson,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Project setup and architecture only.\n'
                    'Gameplay arrives in later sprints.',
                    style: textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
