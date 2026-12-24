import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/game_config.dart';
import 'vintage_frame.dart';

/// Read-only summary of the host's game configuration (all players see it).
class ConfigSummary extends StatelessWidget {
  const ConfigSummary({
    super.key,
    required this.config,
    required this.playerCount,
  });

  final GameConfig config;
  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final villagers = config.villagerCount(playerCount);
    String line(String label, Object value) => '$label: $value';
    return VintageFrame(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'GAME SETUP',
            style: textTheme.titleMedium?.copyWith(
              fontFamily: 'serif',
              letterSpacing: 3,
              color: AppColors.crimson,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            [
              line('Mafia', config.mafiaCount),
              line('Doctor', config.doctorCount),
              line('Detective', config.detectiveCount),
              line('Villagers', villagers < 0 ? 0 : villagers),
              line('Voting', config.votingMode.label),
              line('Ties', config.tieRule.label),
            ].join('\n'),
            style: textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

/// Host-only controls for role counts and rules.
class ConfigControls extends StatelessWidget {
  const ConfigControls({
    super.key,
    required this.config,
    required this.playerCount,
    required this.onChanged,
  });

  final GameConfig config;
  final int playerCount;
  final ValueChanged<GameConfig> onChanged;

  @override
  Widget build(BuildContext context) {
    final problems = config.validate(playerCount);
    return Column(
      children: [
        _CountRow(
          label: 'Mafia',
          value: config.mafiaCount,
          onChanged: (v) => onChanged(config.copyWith(mafiaCount: v)),
        ),
        _CountRow(
          label: 'Doctor',
          value: config.doctorCount,
          max: 1,
          onChanged: (v) => onChanged(config.copyWith(doctorCount: v)),
        ),
        _CountRow(
          label: 'Detective',
          value: config.detectiveCount,
          max: 1,
          onChanged: (v) => onChanged(config.copyWith(detectiveCount: v)),
        ),
        const SizedBox(height: 8),
        _ChoiceRow<VotingMode>(
          label: 'Voting',
          values: VotingMode.values,
          selected: config.votingMode,
          labelOf: (m) => m.label,
          onChanged: (m) => onChanged(config.copyWith(votingMode: m)),
        ),
        _ChoiceRow<TieRule>(
          label: 'Ties',
          values: TieRule.values,
          selected: config.tieRule,
          labelOf: (t) => t.label,
          onChanged: (t) => onChanged(config.copyWith(tieRule: t)),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => onChanged(
            GameConfig.suggestedFor(
              playerCount,
            ).copyWith(votingMode: config.votingMode, tieRule: config.tieRule),
          ),
          child: const Text(
            'USE SUGGESTED ROLES',
            style: TextStyle(color: AppColors.crimson, letterSpacing: 2),
          ),
        ),
        if (problems.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              problems.join('\n'),
              style: const TextStyle(color: AppColors.crimson),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.max = 4,
  });

  final String label;
  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.white, fontSize: 16),
          ),
        ),
        IconButton(
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove, color: AppColors.crimson),
        ),
        Text(
          '$value',
          style: const TextStyle(color: AppColors.white, fontSize: 16),
        ),
        IconButton(
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add, color: AppColors.crimson),
        ),
      ],
    );
  }
}

class _ChoiceRow<T> extends StatelessWidget {
  const _ChoiceRow({
    required this.label,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });

  final String label;
  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                label,
                style: const TextStyle(color: AppColors.white, fontSize: 16),
              ),
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final value in values)
                  ChoiceChip(
                    label: Text(labelOf(value)),
                    selected: value == selected,
                    onSelected: (_) => onChanged(value),
                    selectedColor: AppColors.darkRed,
                    backgroundColor: AppColors.black,
                    labelStyle: TextStyle(
                      color: value == selected
                          ? AppColors.white
                          : AppColors.white.withValues(alpha: 0.65),
                    ),
                    side: const BorderSide(color: AppColors.darkRed),
                    shape: const RoundedRectangleBorder(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
