import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import 'rules_screen.dart';
import 'widgets/mafia_emblem.dart';
import 'widgets/menu_button.dart';
import 'widgets/vintage_frame.dart';

/// Sprint 2 home screen.
///
/// Create/Join arrive in Sprint 3 (local rooms) and Settings in a later
/// sprint, so those items are visibly disabled with a sprint badge rather
/// than pretending to work. "How to Play" is fully functional.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MafiaEmblem(size: 96),
                    const SizedBox(height: 20),
                    Text(
                      'MAFIA',
                      style: textTheme.displaySmall?.copyWith(
                        letterSpacing: 10,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    const DiamondOrnament(),
                    const SizedBox(height: 12),
                    Text(
                      'A local party game for friends in the same room.\n'
                      'No internet. No accounts. Trust no one.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.white.withValues(alpha: 0.72),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    VintageFrame(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const MenuButton(
                            label: 'Create Game',
                            badge: 'SPRINT 3',
                            primary: true,
                            onPressed: null,
                          ),
                          const SizedBox(height: 14),
                          const MenuButton(
                            label: 'Join Game',
                            badge: 'SPRINT 3',
                            onPressed: null,
                          ),
                          const SizedBox(height: 14),
                          MenuButton(
                            label: 'How to Play',
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const RulesScreen(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          const MenuButton(
                            label: 'Settings',
                            badge: 'LATER',
                            onPressed: null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Sprint 2 — splash, home & visual identity',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.white.withValues(alpha: 0.45),
                        letterSpacing: 1.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
