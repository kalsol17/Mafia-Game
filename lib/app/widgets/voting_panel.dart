import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/voting.dart';
import '../../networking/room_protocol.dart';
import 'menu_button.dart';
import 'vintage_frame.dart';

/// Day discussion + voting panel (Sprint 7).
class VotingPanel extends StatelessWidget {
  const VotingPanel({
    super.key,
    required this.players,
    required this.myPlayerId,
    required this.votingOpen,
    required this.dayResolved,
    required this.candidateIds,
    required this.canVote,
    required this.votedCount,
    required this.eligibleCount,
    required this.onVote,
    this.isHost = false,
    this.onStartVoting,
    this.onBeginNight,
    this.publicVotes = const {},
    this.voteCounts = const {},
    this.voteOutcome,
  });

  final List<RoomPlayer> players;
  final String? myPlayerId;
  final bool votingOpen;
  final bool dayResolved;
  final List<String> candidateIds;
  final bool canVote;
  final int votedCount;
  final int eligibleCount;
  final ValueChanged<String> onVote;
  final bool isHost;
  final VoidCallback? onStartVoting;
  final VoidCallback? onBeginNight;
  final Map<String, String> publicVotes;
  final Map<String, int> voteCounts;
  final String? voteOutcome;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final candidates = players
        .where((p) => candidateIds.contains(p.id) && p.id != myPlayerId)
        .toList();
    return VintageFrame(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            'DAY VOTE',
            style: textTheme.titleMedium?.copyWith(
              fontFamily: 'serif',
              letterSpacing: 4,
              color: AppColors.crimson,
            ),
          ),
          const SizedBox(height: 12),
          if (!votingOpen && !dayResolved) ...[
            Text(
              'Discuss face to face. Accuse, defend, lie.',
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (isHost) ...[
              const SizedBox(height: 16),
              MenuButton(
                label: 'Open Voting',
                primary: true,
                onPressed: onStartVoting,
              ),
            ] else ...[
              const SizedBox(height: 8),
              Text(
                'Waiting for the host to open voting…',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.white.withValues(alpha: 0.6),
                ),
              ),
            ],
          ],
          if (votingOpen) ...[
            Text(
              'Voted: $votedCount of $eligibleCount',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            if (canVote) ...[
              for (final candidate in candidates) ...[
                MenuButton(
                  label: 'Vote ${candidate.name}',
                  onPressed: () => onVote(candidate.id),
                ),
                const SizedBox(height: 10),
              ],
              MenuButton(
                label: 'Abstain',
                onPressed: () => onVote(abstainVote),
              ),
            ] else
              Text(
                'Your vote is in. Waiting for the others…',
                style: textTheme.bodyMedium?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: AppColors.white.withValues(alpha: 0.65),
                ),
                textAlign: TextAlign.center,
              ),
          ],
          if (publicVotes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              publicVotes.entries
                  .map((e) => '${e.key} → ${e.value}')
                  .join('\n'),
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.white.withValues(alpha: 0.75),
              ),
              textAlign: TextAlign.center,
            ),
          ],
          if (voteCounts.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              voteCounts.entries.map((e) => '${e.key}: ${e.value}').join(' · '),
              style: textTheme.bodyMedium?.copyWith(color: AppColors.crimson),
              textAlign: TextAlign.center,
            ),
          ],
          if (dayResolved) ...[
            if (voteOutcome != null)
              Text(
                voteOutcome!,
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            if (isHost) ...[
              const SizedBox(height: 16),
              MenuButton(
                label: 'Begin Next Night',
                primary: true,
                onPressed: onBeginNight,
              ),
            ],
          ],
        ],
      ),
    );
  }
}
