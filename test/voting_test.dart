import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_game/domain/game_config.dart';
import 'package:mafia_game/domain/player_role.dart';
import 'package:mafia_game/domain/voting.dart';
import 'package:mafia_game/networking/host_room_server.dart';
import 'package:mafia_game/networking/room_client.dart';

void main() {
  group('tallyVotes', () {
    test('unique leader is eliminated', () {
      final result = tallyVotes({'a': 'x', 'b': 'x', 'c': 'y'});
      expect(result.eliminatedPlayerId, 'x');
      expect(result.isTie, isFalse);
    });

    test('tie has no elimination and lists tied players', () {
      final result = tallyVotes({'a': 'x', 'b': 'y'});
      expect(result.eliminatedPlayerId, isNull);
      expect(result.tiedPlayerIds, containsAll(['x', 'y']));
    });

    test('abstentions do not count', () {
      final result = tallyVotes({'a': abstainVote, 'b': abstainVote});
      expect(result.eliminatedPlayerId, isNull);
      expect(result.counts, isEmpty);
    });
  });

  group('day vote over loopback', () {
    late HostRoomServer server;
    final clients = <RoomClient>[];

    setUp(() async {
      server = HostRoomServer(
        roomName: 'Vote',
        hostName: 'Host',
        roomCode: 'K7QX',
      );
      await server.start(port: 0);
    });

    tearDown(() async {
      for (final client in clients) {
        await client.dispose();
      }
      clients.clear();
      await server.stop();
    });

    Future<void> playNightToDay() async {
      for (final name in ['One', 'Two', 'Three']) {
        final client = RoomClient();
        clients.add(client);
        await client.join(
          hostAddress: '127.0.0.1',
          roomCode: 'K7QX',
          name: name,
          port: server.port,
        );
        client.sendReady(true);
      }
      server.setHostReady(true);
      await server.playersStream
          .firstWhere((players) => players.every((p) => p.isReady))
          .timeout(const Duration(seconds: 5));
      expect(server.startGame(), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 300));

      RoomClient? withRole(PlayerRole role) =>
          clients.where((c) => c.role == role).firstOrNull;
      String idWithRole(PlayerRole role) => withRole(role)?.playerId ?? 'host';

      Future<void> act(PlayerRole role, String targetId) async {
        if (server.hostRole == role) {
          expect(server.submitHostAction(targetId), isNull);
        } else {
          final step = server.nightStep;
          withRole(role)!.sendNightAction(targetId);
          await server.playersStream
              .firstWhere((_) => server.nightStep != step)
              .timeout(const Duration(seconds: 5));
        }
      }

      final villagerId = idWithRole(PlayerRole.villager);
      await act(PlayerRole.mafia, villagerId);
      await act(PlayerRole.doctor, villagerId); // save
      await act(PlayerRole.detective, idWithRole(PlayerRole.mafia));
      expect(server.phase, 'day');
    }

    test('town votes out the Mafia, then night 2 begins', () async {
      await playNightToDay();
      expect(server.startVoting(), isTrue);

      final mafiaId =
          clients
              .where((c) => c.role == PlayerRole.mafia)
              .firstOrNull
              ?.playerId ??
          'host';
      // Everyone except the Mafia votes for the Mafia; Mafia abstains.
      if (mafiaId == 'host') {
        expect(server.submitHostVote(abstainVote), isNull);
      } else {
        expect(server.submitHostVote(mafiaId), isNull);
      }
      for (final client in clients) {
        client.sendVote(client.playerId == mafiaId ? abstainVote : mafiaId);
      }
      await server.playersStream
          .firstWhere((_) => server.dayResolved)
          .timeout(const Duration(seconds: 5));
      expect(server.voteOutcomeText, contains('voted out'));
      final mafiaPlayer = server.players.firstWhere((p) => p.id == mafiaId);
      expect(mafiaPlayer.isAlive, isFalse);

      expect(server.beginNextNight(), isTrue);
      expect(server.phase, 'night');
      expect(server.nightNumber, 2);
    });

    test('secret votes stay hidden until resolution', () async {
      server.updateConfig(const GameConfig(votingMode: VotingMode.secret));
      await playNightToDay();
      server.startVoting();
      final target = server.players.firstWhere((p) => p.id != 'host');
      server.submitHostVote(target.id);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(server.publicVotesByName, isEmpty);
      expect(server.visibleVoteCountsByName, isEmpty);
      expect(server.votedCount, 1);
    });
  });
}
