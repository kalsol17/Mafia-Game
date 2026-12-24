import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_game/domain/game_config.dart';
import 'package:mafia_game/domain/player_role.dart';
import 'package:mafia_game/domain/role_assignment.dart';
import 'package:mafia_game/networking/host_room_server.dart';
import 'package:mafia_game/networking/room_client.dart';

void main() {
  group('assignRoles', () {
    test('deals exactly the configured roles, one per player', () {
      final ids = ['a', 'b', 'c', 'd', 'e', 'f', 'g'];
      final roles = assignRoles(
        playerIds: ids,
        config: GameConfig.suggestedFor(7),
        random: Random(42),
      );
      expect(roles.keys, containsAll(ids));
      int count(PlayerRole role) => roles.values.where((r) => r == role).length;
      expect(count(PlayerRole.mafia), 2);
      expect(count(PlayerRole.doctor), 1);
      expect(count(PlayerRole.detective), 1);
      expect(count(PlayerRole.villager), 3);
    });

    test('rejects invalid setups and duplicate ids', () {
      expect(
        () =>
            assignRoles(playerIds: ['a', 'b', 'c'], config: const GameConfig()),
        throwsArgumentError,
      );
      expect(
        () => assignRoles(
          playerIds: ['a', 'a', 'b', 'c'],
          config: const GameConfig(),
        ),
        throwsArgumentError,
      );
    });
  });

  group('private role delivery', () {
    late HostRoomServer server;
    final clients = <RoomClient>[];

    setUp(() async {
      server = HostRoomServer(
        roomName: 'Roles',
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

    Future<RoomClient> joinReady(String name) async {
      final client = RoomClient();
      clients.add(client);
      await client.join(
        hostAddress: '127.0.0.1',
        roomCode: 'K7QX',
        name: name,
        port: server.port,
      );
      client.sendReady(true);
      return client;
    }

    test('each client receives only its own role at start', () async {
      final guests = [
        await joinReady('One'),
        await joinReady('Two'),
        await joinReady('Three'),
      ];
      server.setHostReady(true);
      // Wait until the host sees everyone ready.
      await server.playersStream
          .firstWhere((players) => players.every((p) => p.isReady))
          .timeout(const Duration(seconds: 5));
      expect(server.canStart, isTrue);

      final roleFutures = guests.map((c) => c.roleStream.first).toList();
      expect(server.startGame(), isTrue);
      final roles = await Future.wait(roleFutures)
          .timeout(const Duration(seconds: 5));

      expect(server.hostRole, isNotNull);
      final allRoles = [server.hostRole!, ...roles];
      // Default config for 4 players: 1 Mafia, 1 Doctor, 1 Detective,
      // 1 Villager.
      expect(allRoles.toSet(), PlayerRole.values.toSet());
      // Non-Mafia never receive teammate names.
      for (final client in guests) {
        if (client.role != PlayerRole.mafia) {
          expect(client.teammates, isEmpty);
        }
      }
    });

    test('joining after start is rejected', () async {
      await joinReady('One');
      await joinReady('Two');
      await joinReady('Three');
      server.setHostReady(true);
      await server.playersStream
          .firstWhere((players) => players.every((p) => p.isReady))
          .timeout(const Duration(seconds: 5));
      expect(server.startGame(), isTrue);

      final late = RoomClient();
      clients.add(late);
      await expectLater(
        late.join(
          hostAddress: '127.0.0.1',
          roomCode: 'K7QX',
          name: 'Late',
          port: server.port,
        ),
        throwsA(
          isA<RoomJoinException>().having(
            (e) => e.message,
            'message',
            contains('already started'),
          ),
        ),
      );
    });
  });
}
