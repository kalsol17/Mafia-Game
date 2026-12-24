import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_game/domain/game_config.dart';
import 'package:mafia_game/networking/host_room_server.dart';
import 'package:mafia_game/networking/room_client.dart';

void main() {
  group('GameConfig', () {
    test('suggested distribution scales with player count', () {
      expect(GameConfig.suggestedFor(4).mafiaCount, 1);
      expect(GameConfig.suggestedFor(7).mafiaCount, 2);
      expect(GameConfig.suggestedFor(10).mafiaCount, 3);
      for (var n = GameConfig.minPlayers; n <= GameConfig.maxPlayers; n++) {
        expect(
          GameConfig.suggestedFor(n).isValidFor(n),
          isTrue,
          reason: 'suggested config should be valid for $n players',
        );
      }
    });

    test('validation catches impossible setups', () {
      expect(const GameConfig().validate(3), isNotEmpty);
      expect(
        const GameConfig(mafiaCount: 3).validate(5),
        contains(contains('fewer than the town')),
      );
      expect(
        const GameConfig(mafiaCount: 0).validate(6),
        contains(contains('at least 1 Mafia')),
      );
      expect(const GameConfig().isValidFor(6), isTrue);
    });

    test('json round-trips', () {
      const config = GameConfig(
        mafiaCount: 2,
        doctorCount: 0,
        votingMode: VotingMode.public,
        tieRule: TieRule.suddenDeath,
      );
      expect(GameConfig.fromJson(config.toJson()), config);
    });
  });

  group('lobby sync', () {
    late HostRoomServer server;

    setUp(() async {
      server = HostRoomServer(
        roomName: 'Lobby',
        hostName: 'Host',
        roomCode: 'K7QX',
      );
      await server.start(port: 0);
    });

    tearDown(() async => server.stop());

    test('ready state and config changes reach clients', () async {
      final client = RoomClient();
      await client.join(
        hostAddress: '127.0.0.1',
        roomCode: 'K7QX',
        name: 'Guest',
        port: server.port,
      );
      expect(client.players.every((p) => !p.isReady), isTrue);

      final readyUpdate = client.playersStream.firstWhere(
        (players) => players.every((p) => p.isReady),
      );
      client.sendReady(true);
      server.setHostReady(true);
      final players = await readyUpdate.timeout(const Duration(seconds: 5));
      expect(players, hasLength(2));

      final configUpdate = client.playersStream.firstWhere(
        (_) => client.config.mafiaCount == 2,
      );
      server.updateConfig(server.config.copyWith(mafiaCount: 2));
      await configUpdate.timeout(const Duration(seconds: 5));
      expect(client.config.mafiaCount, 2);

      await client.dispose();
    });

    test('canStart needs enough ready players and a valid config', () async {
      expect(server.canStart, isFalse);
      server.setHostReady(true);
      // Still only 1 player.
      expect(server.canStart, isFalse);
      expect(server.startProblems.join(), contains('at least 4'));
    });
  });
}
