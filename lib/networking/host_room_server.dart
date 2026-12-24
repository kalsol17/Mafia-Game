import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/game_config.dart';
import '../domain/night_resolution.dart';
import '../domain/voting.dart';
import '../domain/win_condition.dart';
import '../domain/player_role.dart';
import '../domain/role_assignment.dart';
import 'room_protocol.dart';

/// Host-side local room server.
///
/// The host device is the authority. It validates every message, sends
/// each player only their own secret information, and broadcasts only
/// public state (players, phase, announcements).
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
  // Sprint 9: seats retained for disconnected players mid-game,
  // keyed by their reconnect token.
  final Map<String, RoomPlayer> _retainedByToken = {};
  final Map<String, String> _tokenByPlayerId = {};
  final Map<String, String> _detectiveResultByPlayerId = {};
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

  // --- Night phase (Sprint 6) ---
  String _phase = 'lobby'; // lobby | night | day
  String get phase => _phase;
  String? _nightStep; // mafia | doctor | detective | null
  String? get nightStep => _nightStep;
  String _announcement = '';
  String get announcement => _announcement;
  String? _nightOutcomeText;
  String? get nightOutcomeText => _nightOutcomeText;
  int _nightNumber = 0;
  int get nightNumber => _nightNumber;

  final Map<String, String> _mafiaChoices = {}; // playerId -> targetId
  final List<String> _mafiaChoiceOrder = [];
  String? _doctorTarget;
  String? _detectiveTarget;
  bool? _hostDetectiveResult;
  bool? get hostDetectiveResult => _hostDetectiveResult;

  // --- Day voting (Sprint 7) ---
  bool _votingOpen = false;
  bool get votingOpen => _votingOpen;
  final Map<String, String> _votes = {};
  List<String>? _candidates; // null = every living player
  List<String> get candidateIds =>
      _candidates ?? players.where((p) => p.isAlive).map((p) => p.id).toList();
  int _voteRound = 0;
  bool _dayResolved = false;
  bool get dayResolved => _dayResolved;
  Map<String, int> _lastVoteCounts = const {};
  String? _voteOutcomeText;
  String? get voteOutcomeText => _voteOutcomeText;

  int get votedCount => _votes.length;
  int get aliveCount => players.where((p) => p.isAlive).length;

  /// Who may vote this round (sudden death: tied players sit out).
  List<String> get eligibleVoterIds {
    final alive = players.where((p) => p.isAlive).map((p) => p.id);
    if (_voteRound > 1 &&
        _config.tieRule == TieRule.suddenDeath &&
        _candidates != null) {
      return alive.where((id) => !_candidates!.contains(id)).toList();
    }
    return alive.toList();
  }

  bool get hostCanVote =>
      _votingOpen &&
      eligibleVoterIds.contains('host') &&
      !_votes.containsKey('host');

  /// Public vote detail, only in public mode or after resolution.
  Map<String, String> get publicVotesByName {
    if (_config.votingMode != VotingMode.public && !_dayResolved) {
      return const {};
    }
    return {
      for (final entry in _votes.entries)
        _nameOf(entry.key): entry.value == abstainVote
            ? 'abstained'
            : _nameOf(entry.value),
    };
  }

  Map<String, int> get visibleVoteCountsByName {
    final source = _dayResolved
        ? _lastVoteCounts
        : (_config.votingMode == VotingMode.public
              ? tallyVotes(_votes).counts
              : const <String, int>{});
    return {for (final e in source.entries) _nameOf(e.key): e.value};
  }

  /// Host-only: open voting after discussion.
  bool startVoting() {
    if (_phase != 'day' || _votingOpen || _dayResolved) return false;
    _votingOpen = true;
    _voteRound = 1;
    _votes.clear();
    _candidates = null;
    _announcement =
        'Discussion over. Vote for who to eliminate'
        '${_config.votingMode == VotingMode.secret ? ' — votes are secret' : ''}.';
    _broadcastLobby();
    return true;
  }

  String? submitHostVote(String targetId) => _submitVote('host', targetId);

  String? _submitVote(String voterId, String targetId) {
    if (!_votingOpen) return 'Voting is not open.';
    if (!eligibleVoterIds.contains(voterId)) {
      return 'You cannot vote in this round.';
    }
    if (targetId != abstainVote) {
      if (!candidateIds.contains(targetId)) {
        return 'Choose one of the candidates.';
      }
      if (targetId == voterId) return 'You cannot vote for yourself.';
    }
    _votes[voterId] = targetId;
    if (_votes.length >= eligibleVoterIds.length) {
      _resolveVote();
    } else {
      _broadcastLobby();
    }
    return null;
  }

  void _resolveVote() {
    final result = tallyVotes(_votes);
    _lastVoteCounts = result.counts;
    if (result.eliminatedPlayerId != null) {
      final id = result.eliminatedPlayerId!;
      _markEliminated(id);
      _voteOutcomeText = '${_nameOf(id)} was voted out.';
      _finishDay();
      return;
    }
    if (!result.isTie) {
      _voteOutcomeText = 'Everyone abstained. Nobody was eliminated.';
      _finishDay();
      return;
    }
    final tiedNames = result.tiedPlayerIds.map(_nameOf).join(' and ');
    switch (_config.tieRule) {
      case TieRule.noElimination:
        _voteOutcomeText = 'Tie between $tiedNames. Nobody was eliminated.';
        _finishDay();
      case TieRule.revote:
        if (_voteRound >= 2) {
          _voteOutcomeText =
              'Revote tied again between $tiedNames. '
              'Nobody was eliminated.';
          _finishDay();
        } else {
          _voteRound = 2;
          _candidates = result.tiedPlayerIds;
          _votes.clear();
          _announcement =
              'Tie between $tiedNames. Revote — choose between them.';
          _broadcastLobby();
        }
      case TieRule.suddenDeath:
        _voteRound++;
        _candidates = result.tiedPlayerIds;
        _votes.clear();
        _announcement =
            'Tie between $tiedNames. Sudden death — everyone else '
            'votes again, now.';
        _broadcastLobby();
    }
  }

  void _finishDay() {
    _votingOpen = false;
    _dayResolved = true;
    if (_checkGameOver()) return;
    _announcement = '$_voteOutcomeText Night falls soon.';
    _broadcastLobby();
  }

  /// Host-only: begin the next night after a resolved day.
  bool beginNextNight() {
    if (_phase != 'day' || !_dayResolved) return false;
    _dayResolved = false;
    _voteOutcomeText = null;
    _lastVoteCounts = const {};
    _beginNight();
    return true;
  }

  // --- Game over (Sprint 8) ---
  Winner? _winner;
  Winner? get winner => _winner;
  bool get isGameOver => _phase == 'game_over';

  /// All roles by player name — only revealed once the game is over.
  Map<String, String> get revealedRolesByName => isGameOver
      ? {
          for (final player in players)
            player.name: _roles[player.id]?.label ?? 'Villager',
        }
      : const {};

  bool _checkGameOver() {
    final winner = checkWinner(
      roles: _roles,
      alivePlayerIds: players.where((p) => p.isAlive).map((p) => p.id).toSet(),
    );
    if (winner == null) return false;
    _winner = winner;
    _phase = 'game_over';
    _nightStep = null;
    _votingOpen = false;
    _announcement = winner == Winner.town
        ? 'The town wins! Every Mafia member has been eliminated.'
        : 'The Mafia wins! They now control the town.';
    _broadcastLobby();
    return true;
  }

  /// Host-only: reset to the lobby for another game with the same room.
  bool resetToLobby() {
    if (!isGameOver) return false;
    _started = false;
    _phase = 'lobby';
    _winner = null;
    _roles = const {};
    _nightNumber = 0;
    _announcement = '';
    _nightOutcomeText = null;
    _voteOutcomeText = null;
    _dayResolved = false;
    _votingOpen = false;
    _retainedByToken.clear();
    _detectiveResultByPlayerId.clear();
    _host = _host.copyWith(isAlive: true, isReady: false);
    for (final entry in _clients.entries) {
      _clients[entry.key] = entry.value.copyWith(isAlive: true, isReady: false);
    }
    _broadcastLobby();
    return true;
  }

  /// Mafia choices visible to Mafia players only (player name -> target).
  Map<String, String> get mafiaChoicesByName => {
    for (final entry in _mafiaChoices.entries)
      _nameOf(entry.key): _nameOf(entry.value),
  };

  String _nameOf(String id) =>
      players.firstWhere((p) => p.id == id, orElse: () => _host).name;

  bool get hostMustAct =>
      _phase == 'night' && _nightStep != null && _isActor('host');

  bool _isActor(String playerId) {
    final player = players.where((p) => p.id == playerId).firstOrNull;
    if (player == null || !player.isAlive) return false;
    return switch (_nightStep) {
      'mafia' => _roles[playerId] == PlayerRole.mafia,
      'doctor' => _roles[playerId] == PlayerRole.doctor,
      'detective' => _roles[playerId] == PlayerRole.detective,
      _ => false,
    };
  }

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
    _beginNight();
    return true;
  }

  void _beginNight() {
    _nightNumber++;
    _phase = 'night';
    _mafiaChoices.clear();
    _mafiaChoiceOrder.clear();
    _doctorTarget = null;
    _detectiveTarget = null;
    _nightOutcomeText = null;
    _advanceNightStep('mafia');
  }

  void _advanceNightStep(String? step) {
    // Skip steps with no living actor (e.g. Doctor eliminated).
    var current = step;
    while (current != null) {
      _nightStep = current;
      final hasActor = players.any((p) => _isActor(p.id));
      if (hasActor) break;
      current = _nextStep(current);
    }
    _nightStep = current;
    if (current == null) {
      _resolveNight();
      return;
    }
    _announcement = switch (current) {
      'mafia' =>
        'Night $_nightNumber. Everyone, close your eyes. '
            'Mafia, wake up and choose your target.',
      'doctor' =>
        'Mafia, close your eyes. Doctor, wake up and choose '
            'someone to protect.',
      _ =>
        'Doctor, close your eyes. Detective, wake up and '
            'investigate someone.',
    };
    _broadcastLobby();
  }

  String? _nextStep(String step) => switch (step) {
    'mafia' => 'doctor',
    'doctor' => 'detective',
    _ => null,
  };

  /// Host player's own night action. Returns an error or null on success.
  String? submitHostAction(String targetId) => _submitAction('host', targetId);

  String? _submitAction(String playerId, String targetId) {
    if (_phase != 'night' || _nightStep == null) {
      return 'It is not time for night actions.';
    }
    if (!_isActor(playerId)) return 'It is not your turn to act.';
    final target = players.where((p) => p.id == targetId).firstOrNull;
    if (target == null || !target.isAlive) {
      return 'Choose a living player.';
    }
    switch (_nightStep) {
      case 'mafia':
        if (_roles[targetId] == PlayerRole.mafia) {
          return 'The Mafia cannot target their own.';
        }
        if (!_mafiaChoices.containsKey(playerId)) {
          _mafiaChoiceOrder.add(playerId);
        }
        _mafiaChoices[playerId] = targetId;
        _sendMafiaChoices();
        final mafiaAlive = players
            .where((p) => p.isAlive && _roles[p.id] == PlayerRole.mafia)
            .length;
        if (_mafiaChoices.length >= mafiaAlive) {
          _advanceNightStep('doctor');
        } else {
          _broadcastLobby();
        }
      case 'doctor':
        _doctorTarget = targetId;
        _advanceNightStep('detective');
      case 'detective':
        if (targetId == playerId) return 'Investigate someone else.';
        _detectiveTarget = targetId;
        _advanceNightStep(null);
    }
    return null;
  }

  void _sendMafiaChoices() {
    final payload = RoomProtocol.encode({
      'type': 'mafia_choices',
      'choices': mafiaChoicesByName,
    });
    for (final entry in _clients.entries) {
      if (_roles[entry.value.id] == PlayerRole.mafia) {
        try {
          entry.key.write(payload);
        } catch (_) {}
      }
    }
  }

  void _resolveNight() {
    final outcome = resolveNight(
      mafiaTargetId: mafiaConsensus([
        for (final id in _mafiaChoiceOrder) _mafiaChoices[id]!,
      ]),
      doctorTargetId: _doctorTarget,
      detectiveTargetId: _detectiveTarget,
      roles: _roles,
    );
    _phase = 'day';
    _nightStep = null;
    _votingOpen = false;
    _dayResolved = false;
    _votes.clear();
    _candidates = null;
    _voteRound = 0;
    final eliminatedId = outcome.eliminatedPlayerId;
    if (eliminatedId != null) {
      _markEliminated(eliminatedId);
      _nightOutcomeText =
          '${_nameOf(eliminatedId)} was eliminated during the night.';
    } else if (outcome.wasSaved) {
      _nightOutcomeText =
          'The Mafia struck, but the Doctor saved their target. '
          'Nobody was eliminated.';
    } else {
      _nightOutcomeText = 'A quiet night. Nobody was eliminated.';
    }
    _announcement =
        'Everyone, wake up. $_nightOutcomeText '
        'Discuss, then the host opens voting.';
    // Private Detective result.
    if (_detectiveTarget != null && outcome.detectiveTargetIsMafia != null) {
      final detective = players
          .where((p) => _roles[p.id] == PlayerRole.detective)
          .firstOrNull;
      if (detective != null) {
        final resultText = outcome.detectiveTargetIsMafia!
            ? '${_nameOf(_detectiveTarget!)} is Mafia.'
            : '${_nameOf(_detectiveTarget!)} is not Mafia.';
        _detectiveResultByPlayerId[detective.id] = resultText;
        if (detective.id == 'host') {
          _hostDetectiveResult = outcome.detectiveTargetIsMafia;
        } else {
          for (final entry in _clients.entries) {
            if (entry.value.id == detective.id) {
              entry.key.write(
                RoomProtocol.encode({
                  'type': 'detective_result',
                  'result': resultText,
                }),
              );
            }
          }
        }
      }
    }
    if (!_checkGameOver()) {
      _broadcastLobby();
    }
  }

  void _markEliminated(String playerId) {
    if (playerId == 'host') {
      _host = _host.copyWith(isAlive: false);
      return;
    }
    for (final entry in _clients.entries) {
      if (entry.value.id == playerId) {
        _clients[entry.key] = entry.value.copyWith(isAlive: false);
      }
    }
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

  List<RoomPlayer> get players => [
    _host,
    ..._clients.values,
    ..._retainedByToken.values,
  ];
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
      ).timeout(const Duration(seconds: 3));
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
    } catch (_) {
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
            } else if (message['type'] == 'night_action') {
              final current = _clients[socket];
              if (current != null) {
                final error = _submitAction(
                  current.id,
                  (message['targetId'] as String?) ?? '',
                );
                if (error != null) {
                  socket.write(
                    RoomProtocol.encode({
                      'type': 'action_error',
                      'message': error,
                    }),
                  );
                }
              }
            } else if (message['type'] == 'vote') {
              final current = _clients[socket];
              if (current != null) {
                final error = _submitVote(
                  current.id,
                  (message['targetId'] as String?) ?? '',
                );
                if (error != null) {
                  socket.write(
                    RoomProtocol.encode({
                      'type': 'action_error',
                      'message': error,
                    }),
                  );
                }
              }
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
    final token = (message['token'] as String?) ?? '';
    if (token.isNotEmpty && _retainedByToken.containsKey(token)) {
      // Reconnection: restore the player's seat and private state.
      final retained = _retainedByToken.remove(token)!;
      final player = retained.copyWith(isConnected: true);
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
      final role = _roles[player.id];
      if (role != null) {
        socket.write(
          RoomProtocol.encode({
            'type': 'role',
            'role': role.name,
            'teammates': _teammatesFor(player.id),
          }),
        );
      }
      final detectiveResult = _detectiveResultByPlayerId[player.id];
      if (detectiveResult != null) {
        socket.write(
          RoomProtocol.encode({
            'type': 'detective_result',
            'result': detectiveResult,
          }),
        );
      }
      _broadcastLobby();
      if (role == PlayerRole.mafia && _mafiaChoices.isNotEmpty) {
        _sendMafiaChoices();
      }
      return player;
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
    if (token.isNotEmpty) _tokenByPlayerId[player.id] = token;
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
    final player = _clients.remove(socket);
    if (player != null && !_stopping) {
      final token = _tokenByPlayerId[player.id];
      if (_started && token != null) {
        // Keep the seat so the player can reconnect mid-game.
        _retainedByToken[token] = player.copyWith(isConnected: false);
      }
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
      'phase': _phase,
      'nightStep': _nightStep,
      'nightNumber': _nightNumber,
      'announcement': _announcement,
      'nightOutcome': _nightOutcomeText,
      'votingOpen': _votingOpen,
      'dayResolved': _dayResolved,
      'candidateIds': candidateIds,
      'eligibleVoterIds': eligibleVoterIds,
      'votedCount': votedCount,
      'voteOutcome': _voteOutcomeText,
      'publicVotes': publicVotesByName,
      'voteCounts': visibleVoteCountsByName,
      'votingMode': _config.votingMode.name,
      'winner': _winner?.name,
      'revealedRoles': revealedRolesByName,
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
