import 'player_role.dart';

enum Winner { town, mafia }

/// Win check (Sprint 8), run after every elimination.
///
/// Town wins when no Mafia remain. Mafia wins when they reach parity
/// with the town (they can no longer be voted out).
Winner? checkWinner({
  required Map<String, PlayerRole> roles,
  required Set<String> alivePlayerIds,
}) {
  var mafiaAlive = 0;
  var townAlive = 0;
  for (final id in alivePlayerIds) {
    if (roles[id]?.isMafiaAligned ?? false) {
      mafiaAlive++;
    } else {
      townAlive++;
    }
  }
  if (mafiaAlive == 0) return Winner.town;
  if (mafiaAlive >= townAlive) return Winner.mafia;
  return null;
}
