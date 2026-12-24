import 'dart:math';

import 'game_config.dart';
import 'player_role.dart';

/// Assigns secret roles to players (Sprint 5).
///
/// Pure domain logic: shuffles the configured role deck and deals one
/// role per player. Throws [ArgumentError] for an invalid setup so a
/// bad configuration can never silently start a broken game.
Map<String, PlayerRole> assignRoles({
  required List<String> playerIds,
  required GameConfig config,
  Random? random,
}) {
  final problems = config.validate(playerIds.length);
  if (problems.isNotEmpty) {
    throw ArgumentError(problems.join(' '));
  }
  if (playerIds.toSet().length != playerIds.length) {
    throw ArgumentError('Player ids must be unique.');
  }

  final deck = <PlayerRole>[
    ...List.filled(config.mafiaCount, PlayerRole.mafia),
    ...List.filled(config.doctorCount, PlayerRole.doctor),
    ...List.filled(config.detectiveCount, PlayerRole.detective),
    ...List.filled(config.villagerCount(playerIds.length), PlayerRole.villager),
  ]..shuffle(random ?? Random.secure());

  return {for (var i = 0; i < playerIds.length; i++) playerIds[i]: deck[i]};
}
