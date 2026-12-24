import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'menu_button.dart';
import 'vintage_frame.dart';

/// Game-over reveal (Sprint 8): winner + everyone's secret role.
class GameOverPanel extends StatelessWidget {
  const GameOverPanel({
    super.key,
    required this.winner,
    required this.revealedRoles,
    this.isHost = false,
    this.onPlayAgain,
  });

  /// 'town' or 'mafia'.
  final String? winner;
  final Map<String, String> revealedRoles;
  final bool isHost;
  final VoidCallback? onPlayAgain;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final townWon = winner == 'town';
    return VintageFrame(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(
            townWon ? '♠' : '♠',
            style: const TextStyle(fontSize: 40, color: AppColors.crimson),
          ),
          const SizedBox(height: 8),
          Text(
            townWon ? 'THE TOWN WINS' : 'THE MAFIA WINS',
            style: textTheme.headlineSmall?.copyWith(
              fontFamily: 'serif',
              letterSpacing: 4,
              color: AppColors.crimson,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          const DiamondOrnament(),
          const SizedBox(height: 16),
          for (final entry in revealedRoles.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(entry.key, style: textTheme.bodyMedium),
                  Text(
                    entry.value.toUpperCase(),
                    style: textTheme.bodyMedium?.copyWith(
                      color: entry.value == 'Mafia'
                          ? AppColors.crimson
                          : AppColors.white,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
          if (isHost) ...[
            const SizedBox(height: 20),
            MenuButton(
              label: 'Play Again — Same Room',
              primary: true,
              onPressed: onPlayAgain,
            ),
          ],
        ],
      ),
    );
  }
}

/// Banner for eliminated players (Sprint 8 spectator mode).
class SpectatorBanner extends StatelessWidget {
  const SpectatorBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return VintageFrame(
      padding: const EdgeInsets.all(16),
      child: Text(
        'You were eliminated. You are now spectating — watch silently '
        'and reveal nothing until the game ends.',
        style: textTheme.bodyMedium?.copyWith(
          fontStyle: FontStyle.italic,
          color: AppColors.white.withValues(alpha: 0.75),
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
