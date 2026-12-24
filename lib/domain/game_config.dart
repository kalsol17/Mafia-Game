/// Host-configurable game setup (Sprint 4 lobby).
///
/// Pure domain type: validation and suggested role distribution are
/// unit-testable without devices or networking. Actual role assignment
/// arrives in Sprint 5.
enum VotingMode {
  secret('Secret voting'),
  public('Public voting');

  const VotingMode(this.label);
  final String label;
}

enum TieRule {
  revote('Revote between tied'),
  noElimination('No elimination'),
  suddenDeath('Sudden-death vote');

  const TieRule(this.label);
  final String label;
}

class GameConfig {
  const GameConfig({
    this.mafiaCount = 1,
    this.doctorCount = 1,
    this.detectiveCount = 1,
    this.votingMode = VotingMode.secret,
    this.tieRule = TieRule.revote,
  });

  final int mafiaCount;
  final int doctorCount;
  final int detectiveCount;
  final VotingMode votingMode;
  final TieRule tieRule;

  static const int minPlayers = 4;
  static const int maxPlayers = 10;

  int get specialCount => mafiaCount + doctorCount + detectiveCount;

  int villagerCount(int playerCount) => playerCount - specialCount;

  /// Suggested balanced distribution for [playerCount] players.
  static GameConfig suggestedFor(int playerCount) {
    final mafia = switch (playerCount) {
      >= 10 => 3,
      >= 7 => 2,
      _ => 1,
    };
    return GameConfig(
      mafiaCount: mafia,
      doctorCount: playerCount >= 5 ? 1 : 0,
      detectiveCount: playerCount >= 6 ? 1 : 0,
    );
  }

  /// Human-readable problems with this config for [playerCount] players.
  /// Empty list means the setup is valid.
  List<String> validate(int playerCount) {
    final problems = <String>[];
    if (playerCount < minPlayers) {
      problems.add('Need at least $minPlayers players (have $playerCount).');
    }
    if (playerCount > maxPlayers) {
      problems.add('Maximum $maxPlayers players.');
    }
    if (mafiaCount < 1) problems.add('Need at least 1 Mafia.');
    if (doctorCount < 0 || doctorCount > 1) {
      problems.add('Doctor count must be 0 or 1.');
    }
    if (detectiveCount < 0 || detectiveCount > 1) {
      problems.add('Detective count must be 0 or 1.');
    }
    final villagers = villagerCount(playerCount);
    if (villagers < 1) {
      problems.add('Need at least 1 Villager — reduce special roles.');
    }
    final town = playerCount - mafiaCount;
    if (mafiaCount >= town && playerCount >= minPlayers) {
      problems.add('Mafia must be fewer than the town.');
    }
    return problems;
  }

  bool isValidFor(int playerCount) => validate(playerCount).isEmpty;

  GameConfig copyWith({
    int? mafiaCount,
    int? doctorCount,
    int? detectiveCount,
    VotingMode? votingMode,
    TieRule? tieRule,
  }) {
    return GameConfig(
      mafiaCount: mafiaCount ?? this.mafiaCount,
      doctorCount: doctorCount ?? this.doctorCount,
      detectiveCount: detectiveCount ?? this.detectiveCount,
      votingMode: votingMode ?? this.votingMode,
      tieRule: tieRule ?? this.tieRule,
    );
  }

  Map<String, Object?> toJson() => {
    'mafiaCount': mafiaCount,
    'doctorCount': doctorCount,
    'detectiveCount': detectiveCount,
    'votingMode': votingMode.name,
    'tieRule': tieRule.name,
  };

  static GameConfig fromJson(Object? value) {
    if (value is! Map) return const GameConfig();
    int readInt(String key, int fallback) =>
        (value[key] as num?)?.toInt() ?? fallback;
    return GameConfig(
      mafiaCount: readInt('mafiaCount', 1),
      doctorCount: readInt('doctorCount', 1),
      detectiveCount: readInt('detectiveCount', 1),
      votingMode: VotingMode.values.firstWhere(
        (m) => m.name == value['votingMode'],
        orElse: () => VotingMode.secret,
      ),
      tieRule: TieRule.values.firstWhere(
        (t) => t.name == value['tieRule'],
        orElse: () => TieRule.revote,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GameConfig &&
      other.mafiaCount == mafiaCount &&
      other.doctorCount == doctorCount &&
      other.detectiveCount == detectiveCount &&
      other.votingMode == votingMode &&
      other.tieRule == tieRule;

  @override
  int get hashCode =>
      Object.hash(mafiaCount, doctorCount, detectiveCount, votingMode, tieRule);
}
