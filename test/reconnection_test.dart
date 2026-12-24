import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_game/networking/host_room_server.dart';
import 'package:mafia_game/networking/room_client.dart';

void main() {
  test(
    'mid-game disconnect retains seat and reconnect restores role',
    () async {
      final server = HostRoomServer(
        roomName: 'Reconnect',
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
      expect(server.startGame(), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 300));

      final dropped = clients.first;
      final originalId = dropped.playerId;
      final originalRole = dropped.role;
      expect(originalRole, isNotNull);

      dropped.simulateDrop();
      await server.playersStream
          .firstWhere(
            (players) =>
                players.any((p) => p.id == originalId && !p.isConnected),
          )
          .timeout(const Duration(seconds: 5));
      // Seat retained: still 4 players.
      expect(server.players.length, 4);

      // Auto-reconnect (2s retry) restores same id and role.
      await dropped.statusStream
          .firstWhere((status) => status == 'Reconnected.')
          .timeout(const Duration(seconds: 10));
      expect(dropped.playerId, originalId);
      expect(dropped.role, originalRole);
      expect(server.players.length, 4);
      expect(
        server.players.firstWhere((p) => p.id == originalId).isConnected,
        isTrue,
      );

      // A stranger with a fresh token still cannot join mid-game.
      final stranger = RoomClient();
      clients.add(stranger);
      await expectLater(
        stranger.join(
          hostAddress: '127.0.0.1',
          roomCode: 'K7QX',
          name: 'Stranger',
          port: server.port,
        ),
        throwsA(isA<RoomJoinException>()),
      );
    },
  );

  test('lobby disconnect frees the seat', () async {
    final server = HostRoomServer(
      roomName: 'Lobby',
      hostName: 'Host',
      roomCode: 'K7QX',
    );
    await server.start(port: 0);
    final client = RoomClient();
    addTearDown(() async {
      await client.dispose();
      await server.stop();
    });
    await client.join(
      hostAddress: '127.0.0.1',
      roomCode: 'K7QX',
      name: 'Guest',
      port: server.port,
    );
    expect(server.players.length, 2);
    await client.disconnect();
    await server.playersStream
        .firstWhere((players) => players.length == 1)
        .timeout(const Duration(seconds: 5));
    expect(server.players.length, 1);
  });
}
