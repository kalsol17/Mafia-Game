import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../domain/game_config.dart';
import '../domain/player_role.dart';
import 'room_protocol.dart';

/// Client-side connection to a host room, with automatic reconnection
/// (Sprint 9): a persistent token lets the host restore this player's
/// seat, role, and private state after a disconnect.
class RoomClient {
  RoomClient({String? token}) : token = token ?? _generateToken();

  static String _generateToken() {
    final random = Random.secure();
    return List.generate(
      24,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
  }

  /// Persistent identity for reconnection. Never shown to other players.
  final String token;

  Socket? _socket;
  bool _intentionalDisconnect = false;
  bool _reconnecting = false;
  bool get isReconnecting => _reconnecting;
  String? _hostAddress;
  String? _roomCode;
  String? _name;
  int _port = RoomProtocol.tcpPort;
  final _playersController = StreamController<List<RoomPlayer>>.broadcast();
  final _statusController = StreamController<String>.broadcast();

  String? roomName;
  String? playerId;
  List<RoomPlayer> players = const [];
  GameConfig config = const GameConfig();

  /// This player's secret role, sent privately by the host at game start.
  PlayerRole? role;
  List<String> teammates = const [];
  bool gameStarted = false;
  final _roleController = StreamController<PlayerRole>.broadcast();
  Stream<PlayerRole> get roleStream => _roleController.stream;

  // Public night/day state (Sprint 6).
  String phase = 'lobby';
  String? nightStep;
  int nightNumber = 0;
  String announcement = '';
  String? nightOutcome;
  String? detectiveResult;
  Map<String, String> mafiaChoices = const {};

  String? winner;
  Map<String, String> revealedRoles = const {};
  bool get isGameOver => phase == 'game_over';
  bool get amAlive =>
      players.where((p) => p.id == playerId).firstOrNull?.isAlive ?? true;

  bool get mustAct =>
      amAlive &&
      phase == 'night' &&
      ((nightStep == 'mafia' && role == PlayerRole.mafia) ||
          (nightStep == 'doctor' && role == PlayerRole.doctor) ||
          (nightStep == 'detective' && role == PlayerRole.detective));

  // Day voting state (Sprint 7).
  bool votingOpen = false;
  bool dayResolved = false;
  List<String> candidateIds = const [];
  List<String> eligibleVoterIds = const [];
  int votedCount = 0;
  String? voteOutcome;
  Map<String, String> publicVotes = const {};
  Map<String, int> voteCounts = const {};
  String? myVote;

  bool get canVote =>
      votingOpen &&
      playerId != null &&
      eligibleVoterIds.contains(playerId) &&
      myVote == null;

  void sendVote(String targetId) {
    myVote = targetId;
    _socket?.write(RoomProtocol.encode({'type': 'vote', 'targetId': targetId}));
  }

  void sendNightAction(String targetId) {
    _socket?.write(
      RoomProtocol.encode({'type': 'night_action', 'targetId': targetId}),
    );
  }

  Stream<List<RoomPlayer>> get playersStream => _playersController.stream;
  Stream<String> get statusStream => _statusController.stream;
  bool get isConnected => _socket != null;

  /// Connects and joins. Throws [RoomJoinException] with a user-facing
  /// message when the host rejects the join or cannot be reached.
  Future<void> join({
    required String hostAddress,
    required String roomCode,
    required String name,
    int port = RoomProtocol.tcpPort,
  }) async {
    _hostAddress = hostAddress;
    _roomCode = roomCode;
    _name = name;
    _port = port;
    _intentionalDisconnect = false;
    final Socket socket;
    try {
      socket = await Socket.connect(
        hostAddress.trim(),
        port,
        timeout: const Duration(seconds: 6),
      );
    } on SocketException {
      throw const RoomJoinException(
        'Could not reach that host. Check the IP address, and that both '
        'phones are on the same Wi-Fi or hotspot.',
      );
    }
    _socket = socket;
    socket.done.then((_) {}, onError: (_) {});

    final welcome = Completer<void>();
    socket
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(
          (line) {
            final message = RoomProtocol.decode(line);
            if (message == null) return;
            switch (message['type']) {
              case 'welcome':
                roomName = message['roomName'] as String?;
                playerId = message['playerId'] as String?;
                players = RoomPlayer.listFromJson(message['players']);
                config = GameConfig.fromJson(message['config']);
                _playersController.add(players);
                if (!welcome.isCompleted) welcome.complete();
              case 'lobby':
              case 'players':
                players = RoomPlayer.listFromJson(message['players']);
                config = GameConfig.fromJson(message['config']);
                gameStarted = message['started'] == true;
                phase = (message['phase'] as String?) ?? phase;
                nightStep = message['nightStep'] as String?;
                nightNumber =
                    (message['nightNumber'] as num?)?.toInt() ?? nightNumber;
                announcement =
                    (message['announcement'] as String?) ?? announcement;
                nightOutcome = message['nightOutcome'] as String?;
                votingOpen = message['votingOpen'] == true;
                dayResolved = message['dayResolved'] == true;
                candidateIds = (message['candidateIds'] as List? ?? const [])
                    .whereType<String>()
                    .toList();
                eligibleVoterIds =
                    (message['eligibleVoterIds'] as List? ?? const [])
                        .whereType<String>()
                        .toList();
                votedCount =
                    (message['votedCount'] as num?)?.toInt() ?? votedCount;
                if (votedCount == 0) myVote = null;
                voteOutcome = message['voteOutcome'] as String?;
                publicVotes = (message['publicVotes'] as Map? ?? const {}).map(
                  (k, v) => MapEntry('$k', '$v'),
                );
                voteCounts = (message['voteCounts'] as Map? ?? const {}).map(
                  (k, v) => MapEntry('$k', (v as num).toInt()),
                );
                winner = message['winner'] as String?;
                revealedRoles = (message['revealedRoles'] as Map? ?? const {})
                    .map((k, v) => MapEntry('$k', '$v'));
                if (phase == 'lobby') {
                  role = null;
                  teammates = const [];
                  detectiveResult = null;
                  mafiaChoices = const {};
                  myVote = null;
                }
                _playersController.add(players);
              case 'mafia_choices':
                mafiaChoices = (message['choices'] as Map? ?? const {}).map(
                  (k, v) => MapEntry('$k', '$v'),
                );
                _playersController.add(players);
              case 'detective_result':
                detectiveResult = message['result'] as String?;
                _playersController.add(players);
              case 'action_error':
                _statusController.add(
                  (message['message'] as String?) ?? 'Action rejected.',
                );
              case 'role':
                role = PlayerRole.values.firstWhere(
                  (r) => r.name == message['role'],
                  orElse: () => PlayerRole.villager,
                );
                teammates = (message['teammates'] as List? ?? const [])
                    .whereType<String>()
                    .toList();
                gameStarted = true;
                _roleController.add(role!);
                _playersController.add(players);
              case 'error':
                final reason =
                    (message['message'] as String?) ?? 'Join rejected.';
                if (!welcome.isCompleted) {
                  welcome.completeError(RoomJoinException(reason));
                } else {
                  _statusController.add(reason);
                }
            }
          },
          onDone: () {
            _socket = null;
            if (!welcome.isCompleted) {
              welcome.completeError(
                const RoomJoinException('The host closed the connection.'),
              );
            } else if (!_intentionalDisconnect) {
              _scheduleReconnect();
            }
          },
          onError: (_) {
            if (!welcome.isCompleted) {
              welcome.completeError(
                const RoomJoinException('Connection to the host failed.'),
              );
            }
            _socket = null;
          },
          cancelOnError: true,
        );

    socket.write(
      RoomProtocol.encode({
        'type': 'join',
        'name': name.trim(),
        'roomCode': RoomProtocol.normalizeRoomCode(roomCode),
        'token': token,
      }),
    );

    try {
      await welcome.future.timeout(const Duration(seconds: 6));
    } on TimeoutException {
      await disconnect();
      throw const RoomJoinException(
        'The host did not respond. Check the room code and try again.',
      );
    } on RoomJoinException {
      await disconnect();
      rethrow;
    }
  }

  void sendReady(bool isReady) {
    _socket?.write(RoomProtocol.encode({'type': 'ready', 'isReady': isReady}));
  }

  Future<void> _scheduleReconnect() async {
    if (_reconnecting || _hostAddress == null) return;
    _reconnecting = true;
    _statusController.add('Connection lost. Reconnecting…');
    for (var attempt = 0; attempt < 15; attempt++) {
      await Future<void>.delayed(const Duration(seconds: 2));
      if (_intentionalDisconnect) break;
      try {
        await join(
          hostAddress: _hostAddress!,
          roomCode: _roomCode!,
          name: _name!,
          port: _port,
        );
        _statusController.add('Reconnected.');
        _playersController.add(players);
        break;
      } catch (_) {
        _statusController.add('Still reconnecting…');
      }
    }
    _reconnecting = false;
  }

  /// Simulates a dropped connection (used in tests).
  void simulateDrop() {
    _socket?.destroy();
  }

  Future<void> disconnect() async {
    _intentionalDisconnect = true;
    _socket?.destroy();
    _socket = null;
  }

  Future<void> dispose() async {
    await disconnect();
    await _playersController.close();
    await _statusController.close();
    await _roleController.close();
  }
}

class RoomJoinException implements Exception {
  const RoomJoinException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Broadcasts a discovery request and collects room replies for a few
/// seconds. Best-effort: many hotspots block broadcast, so manual IP +
/// room code entry always remains available.
Future<List<DiscoveredRoom>> discoverRooms({
  Duration listenFor = const Duration(seconds: 3),
}) async {
  RawDatagramSocket? socket;
  try {
    socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    socket.broadcastEnabled = true;
    final found = <String, DiscoveredRoom>{};
    final subscription = socket.listen((event) {
      if (event != RawSocketEvent.read) return;
      final datagram = socket!.receive();
      if (datagram == null) return;
      final message = RoomProtocol.decode(
        utf8.decode(datagram.data, allowMalformed: true),
      );
      if (message == null || message['type'] != 'room') return;
      found[datagram.address.address] = DiscoveredRoom(
        roomName: (message['roomName'] as String?) ?? 'MAFIA Room',
        hostName: (message['hostName'] as String?) ?? 'Host',
        hostAddress: datagram.address.address,
        playerCount: (message['playerCount'] as num?)?.toInt() ?? 1,
      );
    });
    socket.send(
      utf8.encode(RoomProtocol.discoveryRequest),
      InternetAddress('255.255.255.255'),
      RoomProtocol.discoveryPort,
    );
    await Future<void>.delayed(listenFor);
    await subscription.cancel();
    return found.values.toList();
  } on SocketException {
    return const [];
  } finally {
    socket?.close();
  }
}
