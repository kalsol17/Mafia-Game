import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_game/domain/game_phase.dart';
import 'package:mafia_game/domain/player_role.dart';

void main() {
  group('PlayerRole', () {
    test('contains the four initial roles', () {
      expect(PlayerRole.values, hasLength(4));
      expect(
        PlayerRole.values.map((role) => role.label),
        containsAll(<String>['Mafia', 'Doctor', 'Detective', 'Villager']),
      );
    });

    test('only Mafia is mafia-aligned', () {
      expect(PlayerRole.mafia.isMafiaAligned, isTrue);
      expect(PlayerRole.doctor.isMafiaAligned, isFalse);
      expect(PlayerRole.detective.isMafiaAligned, isFalse);
      expect(PlayerRole.villager.isMafiaAligned, isFalse);
    });
  });

  group('GamePhase', () {
    test('covers lobby through game over', () {
      expect(GamePhase.values.first, GamePhase.lobby);
      expect(GamePhase.values.last, GamePhase.gameOver);
    });
  });
}
