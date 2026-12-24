import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_game/networking/host_room_server.dart';
import 'package:mafia_game/networking/room_client.dart';
import 'package:mafia_game/networking/room_protocol.dart';

void main() {
  group('RoomProtocol', () {
    test('generates valid 4-character room codes', () {
      for (var i = 0; i < 50; i++) {
        final code = RoomProtocol.generateRoomCode(Random(i));
        expect(code, hasLength(4));
        expect(RoomProtocol.isValidRoomCode(code), isTrue);
      }
      expect(RoomProtocol.isValidRoomCode('O0I1'), isFalse);
      expect(RoomProtocol.isValidRoomCode('ABC'), isFalse);
    });

    test('encode/decode round-trips and rejects garbage', () {
      final encoded = RoomProtocol.encode({'type': 'join', 'name': 'A'});
      expect(RoomProtocol.decode(encoded.trim()), {
        'type': 'join',
        'name': 'A',
      });
      expect(RoomProtocol.decode('not json'), isNull);
      expect(RoomProtocol.decode('[1,2]'), isNull);
    });
  });

  group('host + client over loopback', () {
    late HostRoomServer server;

    setUp(() async {
      server = HostRoomServer(
        roomName: 'Test Room',
        hostName: 'Host',
        roomCode: 'K7QX',
      );
      // Port 0 = ephemeral, avoids clashing with a real room.
      await server.start(port: 0);
    });

    tearDown(() async {
      await server.stop();
    });

    test('client joins with the right code and sees the player list', () async {
      final client = RoomClient();
      await client.join(
        hostAddress: '127.0.0.1',
        roomCode: 'k7qx', // case-insensitive
        name: 'Guest',
        port: server.port,
      );

      expect(client.roomName, 'Test Room');
      expect(client.players.map((p) => p.name), ['Host', 'Guest']);
      expect(server.players.map((p) => p.name), ['Host', 'Guest']);

      await client.dispose();
    });

    test('wrong room code is rejected', () async {
      final client = RoomClient();
      await expectLater(
        client.join(
          hostAddress: '127.0.0.1',
          roomCode: 'ZZZZ',
          name: 'Guest',
          port: server.port,
        ),
        throwsA(
          isA<RoomJoinException>().having(
            (e) => e.message,
            'message',
            contains('Wrong room code'),
          ),
        ),
      );
      await client.dispose();
    });

    test('duplicate names are rejected', () async {
      final first = RoomClient();
      await first.join(
        hostAddress: '127.0.0.1',
        roomCode: 'K7QX',
        name: 'Guest',
        port: server.port,
      );
      final second = RoomClient();
      await expectLater(
        second.join(
          hostAddress: '127.0.0.1',
          roomCode: 'K7QX',
          name: 'guest',
          port: server.port,
        ),
        throwsA(isA<RoomJoinException>()),
      );
      await first.dispose();
      await second.dispose();
    });

    test('second client join is broadcast to the first', () async {
      final first = RoomClient();
      await first.join(
        hostAddress: '127.0.0.1',
        roomCode: 'K7QX',
        name: 'One',
        port: server.port,
      );
      final update = first.playersStream.firstWhere(
        (players) => players.length == 3,
      );
      final second = RoomClient();
      await second.join(
        hostAddress: '127.0.0.1',
        roomCode: 'K7QX',
        name: 'Two',
        port: server.port,
      );
      final players = await update.timeout(const Duration(seconds: 5));
      expect(players.map((p) => p.name), ['Host', 'One', 'Two']);
      await first.dispose();
      await second.dispose();
    });
  });
}
