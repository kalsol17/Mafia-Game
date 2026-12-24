import 'player_role.dart';

/// Outcome of one night (Sprint 6).
class NightOutcome {
  const NightOutcome({
    required this.eliminatedPlayerId,
    required this.wasSaved,
    required this.detectiveTargetIsMafia,
  });

  /// Player eliminated by the Mafia, or null if the Doctor saved them
  /// (or no target was chosen).
  final String? eliminatedPlayerId;

  /// True when the Doctor protected the Mafia's target.
  final bool wasSaved;

  /// Private Detective result: whether their target is Mafia-aligned.
  /// Null when there was no investigation.
  final bool? detectiveTargetIsMafia;
}

/// Pure night resolution.
///
/// Defaults (host options can refine later): the Doctor may protect
/// anyone alive including themselves, and may repeat a target.
NightOutcome resolveNight({
  required String? mafiaTargetId,
  required String? doctorTargetId,
  required String? detectiveTargetId,
  required Map<String, PlayerRole> roles,
}) {
  final saved = mafiaTargetId != null && doctorTargetId == mafiaTargetId;
  return NightOutcome(
    eliminatedPlayerId: saved ? null : mafiaTargetId,
    wasSaved: saved,
    detectiveTargetIsMafia: detectiveTargetId == null
        ? null
        : roles[detectiveTargetId]?.isMafiaAligned ?? false,
  );
}

/// Chooses the Mafia's collective target from individual submissions.
///
/// Majority wins; ties break toward the earliest submission. Returns
/// null when nobody submitted.
String? mafiaConsensus(List<String> submissionsInOrder) {
  if (submissionsInOrder.isEmpty) return null;
  final counts = <String, int>{};
  for (final target in submissionsInOrder) {
    counts[target] = (counts[target] ?? 0) + 1;
  }
  var best = submissionsInOrder.first;
  for (final target in submissionsInOrder) {
    if (counts[target]! > counts[best]!) best = target;
  }
  return best;
}
