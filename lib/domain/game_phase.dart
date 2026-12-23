/// High-level phases of a match (spec section 6).
///
/// Sprint 1 defines the vocabulary only. Validated transitions between
/// phases belong to the game-state work in later sprints.
enum GamePhase {
  lobby('Lobby'),
  roleReveal('Role reveal'),
  night('Night'),
  dayDiscussion('Day discussion'),
  voting('Voting'),
  gameOver('Game over');

  const GamePhase(this.label);

  final String label;
}
