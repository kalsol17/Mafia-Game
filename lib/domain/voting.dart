/// Day voting tally (Sprint 7). Pure domain logic.
class VoteResult {
  const VoteResult({
    required this.counts,
    required this.eliminatedPlayerId,
    required this.tiedPlayerIds,
  });

  /// Votes per candidate (abstentions excluded).
  final Map<String, int> counts;

  /// Unique top candidate, or null on a tie / all abstained.
  final String? eliminatedPlayerId;

  /// Candidates tied for the top, empty when there is a winner.
  final List<String> tiedPlayerIds;

  bool get isTie => tiedPlayerIds.length > 1;
}

const abstainVote = 'abstain';

VoteResult tallyVotes(Map<String, String> votesByVoter) {
  final counts = <String, int>{};
  for (final target in votesByVoter.values) {
    if (target == abstainVote) continue;
    counts[target] = (counts[target] ?? 0) + 1;
  }
  if (counts.isEmpty) {
    return const VoteResult(
      counts: {},
      eliminatedPlayerId: null,
      tiedPlayerIds: [],
    );
  }
  final top = counts.values.reduce((a, b) => a > b ? a : b);
  final leaders = [
    for (final entry in counts.entries)
      if (entry.value == top) entry.key,
  ];
  return VoteResult(
    counts: counts,
    eliminatedPlayerId: leaders.length == 1 ? leaders.single : null,
    tiedPlayerIds: leaders.length > 1 ? leaders : const [],
  );
}
