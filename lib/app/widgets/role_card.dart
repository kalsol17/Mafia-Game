import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/player_role.dart';
import 'mafia_emblem.dart';
import 'menu_button.dart';
import 'vintage_frame.dart';

extension PlayerRolePresentation on PlayerRole {
  String get symbol => switch (this) {
    PlayerRole.mafia => '♠',
    PlayerRole.doctor => '✚',
    PlayerRole.detective => '◎',
    PlayerRole.villager => '◆',
  };

  String get description => switch (this) {
    PlayerRole.mafia =>
      'Wake at night with your fellow Mafia and choose a victim. '
          'By day, blend in and mislead the town.',
    PlayerRole.doctor =>
      'Wake at night and choose one player to protect from the Mafia.',
    PlayerRole.detective =>
      'Wake at night and investigate one player to learn their allegiance.',
    PlayerRole.villager =>
      'You have no night power. Discuss, accuse, and vote wisely.',
  };
}

/// Private role reveal card. The role stays hidden until the player
/// deliberately reveals it, and can be hidden again immediately.
class RoleRevealCard extends StatefulWidget {
  const RoleRevealCard({
    super.key,
    required this.playerName,
    required this.role,
    this.teammates = const [],
  });

  final String playerName;
  final PlayerRole role;

  /// Fellow Mafia names — only ever passed to Mafia players.
  final List<String> teammates;

  @override
  State<RoleRevealCard> createState() => _RoleRevealCardState();
}

class _RoleRevealCardState extends State<RoleRevealCard> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return VintageFrame(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          if (!_revealed) ...[
            const MafiaEmblem(size: 88),
            const SizedBox(height: 16),
            Text(
              '${widget.playerName}, your role is secret.',
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Make sure nobody else can see your screen.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.white.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            MenuButton(
              label: 'Reveal My Role',
              primary: true,
              onPressed: () => setState(() => _revealed = true),
            ),
          ] else ...[
            Text(
              widget.role.symbol,
              style: const TextStyle(fontSize: 44, color: AppColors.crimson),
            ),
            const SizedBox(height: 8),
            Text(
              widget.role.label.toUpperCase(),
              style: textTheme.displaySmall?.copyWith(
                color: AppColors.crimson,
                letterSpacing: 6,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const DiamondOrnament(),
            const SizedBox(height: 12),
            Text(
              widget.role.description,
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (widget.teammates.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Your fellow Mafia: ${widget.teammates.join(', ')}',
                style: textTheme.bodyMedium?.copyWith(color: AppColors.crimson),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 20),
            MenuButton(
              label: 'Hide Role',
              onPressed: () => setState(() => _revealed = false),
            ),
          ],
        ],
      ),
    );
  }
}
