import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/game_config.dart';
import '../domain/player_role.dart';
import '../domain/role_assignment.dart';
import 'room_protocol.dart';

/// Host-side local room server (Sprint 3).
///
/// The host device is the authority. Clients join with the room code,
/// the host validates every message, and everyone receives the public
/// player list. No secret game state exists yet in this sprint.
class HostRoomServer {
  HostRoomServer({
    required this.roomName,
    required this.hostName,
    String? roomCode,
  }) : roomCode = roomCode ?? RoomProtocol.generateRoomCode();

  final String roomName;
  final String hostName;
  final String roomCode;

  ServerSocket? _server;
  RawDatagramSocket? _discovery;
  final _playersController = StreamController<List<RoomPlayer>>.broadcast();
  final Map<Socket, RoomPlayer> _clients = {};
  late RoomPlayer _host = RoomPlayer(id: 'host', name: hostName, isHost: true);

  GameConfig _config = const GameConfig();
  GameConfig get config => _config;

  Map<String, PlayerRole> _roles = const {};
  bool _stopping = false;
  bool _started = false;
  bool get isStarted => _started;

  /// The host player's own secret role (null before start).
  PlayerRole? get hostRole => _roles['host'];

  /// Fellow Mafia names for the host, if the host is Mafia.
  List<String> get hostTeammates => _teammatesFor('host');

  List<String> _teammatesFor(String playerId) {
    if (_roles[playerId] != PlayerRole.mafia) return const [];
    return [
      for (final player in players)
        if (player.id != playerId && _roles[player.id] == PlayerRole.mafia)
          player.name,
    ];
  }

  /// Starts the game: shuffles roles and sends each client ONLY its own
  /// role (plus fellow-Mafia names for Mafia players). Roles are never
  /// broadcast. Returns false when the lobby is not ready to start.
  bool startGame() {
    if (_started || !canStart) return false;
    _roles = assignRoles(
      playerIds: players.map((p) => p.id).toList(),
      config: _config,
    );
    _started = true;
    for (final entry in _clients.entries) {
      final player = entry.value;
      entry.key.write(
        RoomProtocol.encode({
          'type': 'role',
          'role': _roles[player.id]!.name,
          'teammates': _teammatesFor(player.id),
        }),
      );
    }
    _broadcastLobby();
    return true;
  }

  /// Everyone ready, enough players, and a valid role setup.
  bool get canStart =>
      players.length >= GameConfig.minPlayers &&
      players.every((p) => p.isReady) &&
      _config.isValidFor(players.length);

  List<String> get startProblems => [
    ..._config.validate(players.length),
    if (players.any((p) => !p.isReady)) 'Waiting for everyone to be ready.',
  ];

  int get port => _server?.port ?? RoomProtocol.tcpPort;
  bool get isRunning => _server != null;

  List<RoomPlayer> get players => [_host, ..._clients.values];
  Stream<List<RoomPlayer>> get playersStream => _playersController.stream;

  Future<void> start({int port = RoomProtocol.tcpPort}) async {
    _server = await ServerSocket.bind(InternetAddress.anyIPv4, port);
    _server!.listen(_handleClient, onError: (_) {});
    await _startDiscovery();
    _emitPlayers();
  }

  Future<void> _startDiscovery() async {
    try {
      _discovery = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        RoomProtocol.discoveryPort,
      );
      _discovery!.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = _discovery!.receive();
        if (datagram == null) return;
        final text = utf8.decode(datagram.data, allowMalformed: true).trim();
        if (text != RoomProtocol.discoveryRequest) return;
        final reply = utf8.encode(
          jsonEncode({
            'type': 'room',
            'roomName': roomName,
            'hostName': hostName,
            'playerCount': players.length,
          }),
        );
        _discovery!.send(reply, datagram.address, datagram.port);
      });
    } on SocketException {
      // Discovery is best-effort; manual IP + code always remains.
      _discovery = null;
    }
  }

  void _handleClient(Socket socket) {
    // Swallow async write errors (e.g. broken pipe on disconnect).
    socket.done.then((_) {}, onError: (_) {});
    RoomPlayer? player;
    socket
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(
          (line) {
            final message = RoomProtocol.decode(line);
            if (message == null) return;
            if (player == null) {
              player = _handleJoin(socket, message);
            } else if (message['type'] == 'ready') {
              final current = _clients[socket];
              if (current != null) {
                _clients[socket] = current.copyWith(
                  isReady: message['isReady'] == true,
                );
                _broadcastLobby();
              }
            }
          },
          onDone: () => _removeClient(socket),
          onError: (_) => _removeClient(socket),
          cancelOnError: true,
        );
  }

  RoomPlayer? _handleJoin(Socket socket, Map<String, Object?> message) {
    void reject(String reason) {
      socket.write(RoomProtocol.encode({'type': 'error', 'message': reason}));
      socket.destroy();
    }

    if (message['type'] != 'join') {
      reject('Expected a join request.');
      return null;
    }
    if (_started) {
      reject('This game has already started.');
      return null;
    }
    final code = RoomProtocol.normalizeRoomCode(
      (message['roomCode'] as String?) ?? '',
    );
    if (code != roomCode) {
      reject('Wrong room code.');
      return null;
    }
    final name = ((message['name'] as String?) ?? '').trim();
    if (name.isEmpty || name.length > 24) {
      reject('Enter a name (1–24 characters).');
      return null;
    }
    if (players.length >= RoomProtocol.maxPlayers) {
      reject('This room is full (10 players).');
      return null;
    }
    if (players.any((p) => p.name.toLowerCase() == name.toLowerCase())) {
      reject('That name is already taken in this room.');
      return null;
    }

    final player = RoomPlayer(
      id: 'p${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      isHost: false,
    );
    _clients[socket] = player;
    socket.write(
      RoomProtocol.encode({
        'type': 'welcome',
        'roomName': roomName,
        'playerId': player.id,
        'players': players.map((p) => p.toJson()).toList(),
        'config': _config.toJson(),
      }),
    );
    _broadcastLobby();
    return player;
  }

  void _removeClient(Socket socket) {
    if (_clients.remove(socket) != null && !_stopping) {
      _broadcastLobby();
    }
    socket.destroy();
  }

  /// Host-only: update the game configuration and tell everyone.
  void updateConfig(GameConfig config) {
    _config = config;
    _broadcastLobby();
  }

  /// Host-only: set the host's own ready state.
  void setHostReady(bool isReady) {
    _host = _host.copyWith(isReady: isReady);
    _broadcastLobby();
  }

  void _broadcastLobby() {
    final payload = RoomProtocol.encode({
      'type': 'lobby',
      'players': players.map((p) => p.toJson()).toList(),
      'config': _config.toJson(),
      'started': _started,
    });
    for (final socket in _clients.keys.toList()) {
      try {
        socket.write(payload);
      } catch (_) {
        _clients.remove(socket);
      }
    }
    _emitPlayers();
  }

  void _emitPlayers() {
    if (!_playersController.isClosed) {
      _playersController.add(players);
    }
  }

  Future<void> stop() async {
    _stopping = true;
    for (final socket in _clients.keys.toList()) {
      socket.destroy();
    }
    _clients.clear();
    _discovery?.close();
    _discovery = null;
    await _server?.close();
    _server = null;
    await _playersController.close();
  }
}

/// Local IPv4 addresses of this device, for showing joiners where to connect.
Future<List<String>> localIpv4Addresses() async {
  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    final addresses = <String>{
      for (final interface in interfaces)
        for (final address in interface.addresses) address.address,
    };
    return addresses.toList()..sort();
  } on SocketException {
    return const [];
  }
}
