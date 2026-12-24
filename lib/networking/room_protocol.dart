import 'dart:convert';
import 'dart:math';

/// Sprint 3 local-room wire protocol.
///
/// Transport is newline-delimited JSON over a TCP socket on the local
/// network (same Wi-Fi or hotspot). No internet, no accounts. Discovery
/// uses a small UDP broadcast; manual IP + room code is the fallback.
abstract final class RoomProtocol {
  static const int tcpPort = 40404;
  static const int discoveryPort = 40405;
  static const int maxPlayers = 10;
  static const String discoveryRequest = 'MAFIA_DISCOVER_V1';

  static String encode(Map<String, Object?> message) =>
      '${jsonEncode(message)}\n';

  static Map<String, Object?>? decode(String line) {
    try {
      final value = jsonDecode(line);
      if (value is Map<String, dynamic>) {
        return value.cast<String, Object?>();
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  /// 4-character room code without look-alike characters (no O/0/I/1).
  static String generateRoomCode([Random? random]) {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = random ?? Random.secure();
    return List.generate(
      4,
      (_) => alphabet[rng.nextInt(alphabet.length)],
    ).join();
  }

  static bool isValidRoomCode(String code) =>
      RegExp(r'^[A-HJ-NP-Z2-9]{4}$').hasMatch(code.trim().toUpperCase());

  static String normalizeRoomCode(String code) => code.trim().toUpperCase();
}

/// A player as shown in a room/lobby (identity + readiness, no roles yet).
class RoomPlayer {
  const RoomPlayer({
    required this.id,
    required this.name,
    required this.isHost,
    this.isReady = false,
    this.isAlive = true,
    this.isConnected = true,
  });

  final String id;
  final String name;
  final bool isHost;
  final bool isReady;
  final bool isAlive;
  final bool isConnected;

  RoomPlayer copyWith({bool? isReady, bool? isAlive, bool? isConnected}) =>
      RoomPlayer(
        id: id,
        name: name,
        isHost: isHost,
        isReady: isReady ?? this.isReady,
        isAlive: isAlive ?? this.isAlive,
        isConnected: isConnected ?? this.isConnected,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'isHost': isHost,
    'isReady': isReady,
    'isAlive': isAlive,
    'isConnected': isConnected,
  };

  static RoomPlayer? fromJson(Object? value) {
    if (value is! Map) return null;
    final id = value['id'];
    final name = value['name'];
    if (id is! String || name is! String) return null;
    return RoomPlayer(
      id: id,
      name: name,
      isHost: value['isHost'] == true,
      isReady: value['isReady'] == true,
      isAlive: value['isAlive'] != false,
      isConnected: value['isConnected'] != false,
    );
  }

  static List<RoomPlayer> listFromJson(Object? value) {
    if (value is! List) return const [];
    return value.map(RoomPlayer.fromJson).whereType<RoomPlayer>().toList();
  }
}

/// A room found through UDP discovery.
class DiscoveredRoom {
  const DiscoveredRoom({
    required this.roomName,
    required this.hostName,
    required this.hostAddress,
    required this.playerCount,
  });

  final String roomName;
  final String hostName;
  final String hostAddress;
  final int playerCount;
}
