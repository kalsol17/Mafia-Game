import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_game/domain/player_role.dart';
import 'package:mafia_game/domain/voting.dart';
import 'package:mafia_game/domain/win_condition.dart';
import 'package:mafia_game/networking/host_room_server.dart';
import 'package:mafia_game/networking/room_client.dart';

void main() {
  group('checkWinner', () {
    const roles = {
      'm1': PlayerRole.mafia,
      'm2': PlayerRole.mafia,
      'd': PlayerRole.doctor,
      'v': PlayerRole.villager,
    };

    test('town wins when all mafia are out', () {
      expect(
        checkWinner(roles: roles, alivePlayerIds: {'d', 'v'}),
        Winner.town,
      );
    });

    test('mafia wins at parity', () {
      expect(
        checkWinner(roles: roles, alivePlayerIds: {'m1', 'd'}),
        Winner.mafia,
      );
      expect(
        checkWinner(roles: roles, alivePlayerIds: {'m1', 'm2', 'd', 'v'}),
        Winner.mafia,
      );
    });

    test('game continues otherwise', () {
      expect(
        checkWinner(roles: roles, alivePlayerIds: {'m1', 'd', 'v'}),
        isNull,
      );
    });
  });

  test('voting out the last Mafia ends the game and reveals roles', () async {
    final server = HostRoomServer(
      roomName: 'Final',
      hostName: 'Host',
      roomCode: 'K7QX',
    );
    await server.start(port: 0);
    final clients = <RoomClient>[];
    addTearDown(() async {
      for (final client in clients) {
        await client.dispose();
      }
      await server.stop();
    });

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
    server.startGame();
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
    await act(PlayerRole.doctor, villagerId);
    await act(PlayerRole.detective, idWithRole(PlayerRole.mafia));
    expect(server.phase, 'day');
    expect(server.revealedRolesByName, isEmpty);

    server.startVoting();
    final mafiaId = idWithRole(PlayerRole.mafia);
    if (mafiaId == 'host') {
      server.submitHostVote(abstainVote);
    } else {
      server.submitHostVote(mafiaId);
    }
    for (final client in clients) {
      client.sendVote(client.playerId == mafiaId ? abstainVote : mafiaId);
    }
    await server.playersStream
        .firstWhere((_) => server.isGameOver)
        .timeout(const Duration(seconds: 5));
    expect(server.winner, Winner.town);
    expect(server.revealedRolesByName.length, 4);
    expect(server.revealedRolesByName.values, contains('Mafia'));

    // Clients receive the reveal too.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(clients.first.isGameOver, isTrue);
    expect(clients.first.winner, 'town');
    expect(clients.first.revealedRoles.length, 4);

    // Play again resets to lobby with everyone alive and unready.
    expect(server.resetToLobby(), isTrue);
    expect(server.phase, 'lobby');
    expect(server.players.every((p) => p.isAlive && !p.isReady), isTrue);
  });
}
