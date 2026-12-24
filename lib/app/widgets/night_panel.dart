import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/player_role.dart';
import '../../networking/room_protocol.dart';
import 'menu_button.dart';
import 'vintage_frame.dart';

/// Night/day panel shown to every player (Sprint 6).
///
/// Everyone sees the public announcement. Only the player(s) whose turn
/// it is see target buttons; everyone else is told to keep eyes closed.
class NightPanel extends StatelessWidget {
  const NightPanel({
    super.key,
    required this.announcement,
    required this.mustAct,
    required this.myRole,
    required this.players,
    required this.myPlayerId,
    required this.onAction,
    this.mafiaChoices = const {},
    this.detectiveResult,
    this.isDay = false,
  });

  final String announcement;
  final bool mustAct;
  final PlayerRole? myRole;
  final List<RoomPlayer> players;
  final String? myPlayerId;
  final ValueChanged<String> onAction;
  final Map<String, String> mafiaChoices;
  final String? detectiveResult;
  final bool isDay;

  String get _actionPrompt => switch (myRole) {
    PlayerRole.mafia => 'Choose your target',
    PlayerRole.doctor => 'Choose someone to protect',
    PlayerRole.detective => 'Choose someone to investigate',
    _ => '',
  };

  bool _isValidTarget(RoomPlayer player) {
    if (!player.isAlive) return false;
    return switch (myRole) {
      // Mafia targets are filtered by the host too; here we only hide
      // ourselves — fellow Mafia are excluded via teammates in the UI
      // caller by name if needed. Host validation is authoritative.
      PlayerRole.detective => player.id != myPlayerId,
      _ => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return VintageFrame(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            isDay ? 'DAY' : 'NIGHT',
            style: textTheme.titleMedium?.copyWith(
              fontFamily: 'serif',
              letterSpacing: 4,
              color: AppColors.crimson,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            announcement,
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (detectiveResult != null) ...[
            const SizedBox(height: 12),
            Text(
              'Detective result: $detectiveResult',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.crimson),
              textAlign: TextAlign.center,
            ),
          ],
          if (mafiaChoices.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              mafiaChoices.entries
                  .map((e) => '${e.key} chose ${e.value}')
                  .join('\n'),
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.white.withValues(alpha: 0.75),
              ),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 16),
          if (mustAct) ...[
            Text(
              _actionPrompt.toUpperCase(),
              style: textTheme.bodySmall?.copyWith(
                letterSpacing: 2,
                color: AppColors.crimson,
              ),
            ),
            const SizedBox(height: 12),
            for (final player in players.where(_isValidTarget)) ...[
              MenuButton(
                label: player.name,
                onPressed: () => onAction(player.id),
              ),
              const SizedBox(height: 10),
            ],
          ] else if (!isDay)
            Text(
              'Keep your eyes closed…',
              style: textTheme.bodyMedium?.copyWith(
                fontStyle: FontStyle.italic,
                color: AppColors.white.withValues(alpha: 0.65),
              ),
            ),
        ],
      ),
    );
  }
}
