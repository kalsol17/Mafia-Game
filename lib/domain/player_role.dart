/// Secret roles for the initial version (spec section 5).
///
/// Pure domain type: no UI, networking, or storage dependencies, so the
/// future rules engine can be unit-tested without devices.
enum PlayerRole {
  mafia('Mafia'),
  doctor('Doctor'),
  detective('Detective'),
  villager('Villager');

  const PlayerRole(this.label);

  final String label;

  /// Whether this role wins with the Mafia team.
  bool get isMafiaAligned => this == PlayerRole.mafia;
}
