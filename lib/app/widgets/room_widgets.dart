import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../networking/room_protocol.dart';
import 'vintage_frame.dart';

/// Gothic text field used by the create/join room forms.
class RoomTextField extends StatelessWidget {
  const RoomTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.maxLength,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      maxLength: maxLength,
      style: const TextStyle(color: AppColors.white),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        counterText: '',
        labelStyle: TextStyle(
          color: AppColors.white.withValues(alpha: 0.7),
          letterSpacing: 1.5,
        ),
        hintStyle: TextStyle(color: AppColors.white.withValues(alpha: 0.35)),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: AppColors.darkRed),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: AppColors.crimson),
        ),
      ),
    );
  }
}

/// Public player list shown to everyone in the room (no secret data).
class PlayerList extends StatelessWidget {
  const PlayerList({super.key, required this.players});

  final List<RoomPlayer> players;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return VintageFrame(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PLAYERS ${players.length}/${RoomProtocol.maxPlayers}',
            style: textTheme.titleMedium?.copyWith(
              fontFamily: 'serif',
              letterSpacing: 3,
              color: AppColors.crimson,
            ),
          ),
          const SizedBox(height: 12),
          if (players.isEmpty)
            Text('No players yet.', style: textTheme.bodyMedium)
          else
            for (final player in players)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Transform.rotate(
                      angle: 0.785398,
                      child: Container(
                        width: 6,
                        height: 6,
                        color: player.isHost
                            ? AppColors.crimson
                            : AppColors.darkRed,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(player.name, style: textTheme.bodyMedium),
                    ),
                    if (player.isHost)
                      Text(
                        'HOST  ',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.crimson,
                          letterSpacing: 2,
                        ),
                      ),
                    Text(
                      !player.isAlive
                          ? 'ELIMINATED'
                          : player.isReady
                          ? 'READY'
                          : 'NOT READY',
                      style: textTheme.bodySmall?.copyWith(
                        color: player.isReady
                            ? AppColors.crimson
                            : AppColors.white.withValues(alpha: 0.45),
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
