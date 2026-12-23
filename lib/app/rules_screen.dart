import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import 'widgets/vintage_frame.dart';

/// Static "How to Play" screen (Sprint 2).
///
/// Describes the traditional game. Exact house rules (role counts, Doctor
/// limits, tie-breaking, and similar) become host options in later sprints.
class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  static const _sections = <(String, String)>[
    (
      'The idea',
      'Everyone sits together in the same room. Most players are Villagers, '
          'but a few are secretly Mafia. The town must find and eliminate '
          'the Mafia before the Mafia quietly eliminate the town. Your '
          'phone holds your secret role — never show it to anyone.',
    ),
    (
      'Roles',
      'Mafia — wake at night and choose a victim together.\n'
          'Doctor — wake at night and choose one player to protect.\n'
          'Detective — wake at night and investigate one player.\n'
          'Villager — no night power; your weapon is discussion and voting.',
    ),
    (
      'Night',
      'Everyone closes their eyes. The Mafia wake and silently choose a '
          'target, then the Doctor chooses someone to protect, then the '
          'Detective investigates one player. Actions are submitted '
          'privately on each phone.',
    ),
    (
      'Day',
      'Everyone wakes and learns what happened during the night. Discuss '
          'face-to-face: accuse, defend, and watch who is lying. Then the '
          'town votes to eliminate one player.',
    ),
    (
      'Winning',
      'The town wins by eliminating every Mafia member. The Mafia win '
          'when they can no longer be outvoted by the remaining town.',
    ),
    (
      'Eliminated players',
      'If you are eliminated, you become a spectator. You may watch, but '
          'you cannot vote, act at night, or reveal secret information '
          'until the match ends.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('HOW TO PLAY'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.white,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Center(child: DiamondOrnament()),
                const SizedBox(height: 24),
                for (final (title, body) in _sections) ...[
                  VintageFrame(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title.toUpperCase(),
                          style: textTheme.titleMedium?.copyWith(
                            fontFamily: 'serif',
                            letterSpacing: 3,
                            color: AppColors.crimson,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(body, style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  'Host options for role counts, voting style, and tie rules '
                  'arrive with the gameplay sprints.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.white.withValues(alpha: 0.55),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
