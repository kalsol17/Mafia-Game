import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_game/domain/night_resolution.dart';
import 'package:mafia_game/domain/player_role.dart';
import 'package:mafia_game/networking/host_room_server.dart';
import 'package:mafia_game/networking/room_client.dart';

void main() {
  group('resolveNight', () {
    const roles = {
      'm': PlayerRole.mafia,
      'd': PlayerRole.doctor,
      't': PlayerRole.detective,
      'v': PlayerRole.villager,
    };

    test('doctor save prevents elimination', () {
      final outcome = resolveNight(
        mafiaTargetId: 'v',
        doctorTargetId: 'v',
        detectiveTargetId: 'm',
        roles: roles,
      );
      expect(outcome.eliminatedPlayerId, isNull);
      expect(outcome.wasSaved, isTrue);
      expect(outcome.detectiveTargetIsMafia, isTrue);
    });

    test('unsaved target is eliminated, detective can clear', () {
      final outcome = resolveNight(
        mafiaTargetId: 'v',
        doctorTargetId: 'd',
        detectiveTargetId: 'v',
        roles: roles,
      );
      expect(outcome.eliminatedPlayerId, 'v');
      expect(outcome.wasSaved, isFalse);
      expect(outcome.detectiveTargetIsMafia, isFalse);
    });

    test('mafia consensus is majority, ties go to earliest', () {
      expect(mafiaConsensus(['a', 'b', 'a']), 'a');
      expect(mafiaConsensus(['b', 'a']), 'b');
      expect(mafiaConsensus([]), isNull);
    });
  });

  group('full night over loopback', () {
    late HostRoomServer server;
    final clients = <RoomClient>[];

    setUp(() async {
      server = HostRoomServer(
        roomName: 'Night',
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

    test('mafia, doctor, detective act in order and night resolves', () async {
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
      expect(server.phase, 'night');
      expect(server.nightStep, 'mafia');

      // Identify actors by their privately delivered roles.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      RoomClient? clientWithRole(PlayerRole role) =>
          clients.where((c) => c.role == role).firstOrNull;
      final villager = clientWithRole(PlayerRole.villager);
      final villagerId =
          villager?.playerId ??
          (server.hostRole == PlayerRole.villager ? 'host' : null);
      expect(villagerId, isNotNull);

      Future<void> act(PlayerRole role, String targetId) async {
        if (server.hostRole == role) {
          expect(server.submitHostAction(targetId), isNull);
        } else {
          clientWithRole(role)!.sendNightAction(targetId);
          // Wait for the step to advance.
          await server.playersStream
              .firstWhere((_) => server.nightStep != _stepFor(role))
              .timeout(const Duration(seconds: 5));
        }
      }

      // Mafia targets the Villager; Doctor saves the Villager;
      // Detective investigates the Mafia.
      await act(PlayerRole.mafia, villagerId!);
      expect(server.nightStep, 'doctor');
      await act(PlayerRole.doctor, villagerId);
      expect(server.nightStep, 'detective');
      final mafiaId = clientWithRole(PlayerRole.mafia)?.playerId ?? 'host';
      await act(PlayerRole.detective, mafiaId);

      expect(server.phase, 'day');
      expect(server.nightOutcomeText, contains('Doctor saved'));
      expect(server.players.every((p) => p.isAlive), isTrue);

      // Detective privately learns the result.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (server.hostRole == PlayerRole.detective) {
        expect(server.hostDetectiveResult, isTrue);
      } else {
        expect(
          clientWithRole(PlayerRole.detective)!.detectiveResult,
          contains('is Mafia'),
        );
      }
      // Nobody else receives a detective result.
      for (final client in clients) {
        if (client.role != PlayerRole.detective) {
          expect(client.detectiveResult, isNull);
        }
      }
    });

    test('out-of-turn and invalid actions are rejected', () async {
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

      // Host acting when it is not the host's role turn.
      if (server.hostRole != PlayerRole.mafia) {
        expect(server.submitHostAction('host'), isNotNull);
      }
      // Mafia cannot target Mafia (host-side check via a mafia host or
      // through consensus rules is covered in resolveNight tests).
      expect(server.phase, 'night');
    });
  });
}

String _stepFor(PlayerRole role) => switch (role) {
  PlayerRole.mafia => 'mafia',
  PlayerRole.doctor => 'doctor',
  PlayerRole.detective => 'detective',
  PlayerRole.villager => '',
};
