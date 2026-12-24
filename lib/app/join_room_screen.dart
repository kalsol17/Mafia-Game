import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';

import '../core/theme/app_colors.dart';
import '../networking/room_client.dart';
import '../networking/room_protocol.dart';
import 'widgets/lobby_widgets.dart';
import 'widgets/menu_button.dart';
import 'widgets/game_over_panel.dart';
import 'widgets/night_panel.dart';
import 'widgets/voting_panel.dart';
import 'widgets/role_card.dart';
import 'widgets/room_widgets.dart';
import 'widgets/vintage_frame.dart';

/// Sprint 3: join a local room by discovery or manual IP + room code.
class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({super.key});

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _codeController = TextEditingController();
  RoomClient? _client;
  List<RoomPlayer> _players = const [];
  List<DiscoveredRoom> _discovered = const [];
  StreamSubscription<List<RoomPlayer>>? _playersSub;
  StreamSubscription<String>? _statusSub;
  bool _wasMyTurn = false;
  String? _error;
  String? _status;
  bool _busy = false;
  bool _searching = false;
  bool _ready = false;

  @override
  void dispose() {
    _playersSub?.cancel();
    _statusSub?.cancel();
    _client?.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    setState(() {
      _searching = true;
      _error = null;
    });
    final rooms = await discoverRooms();
    if (!mounted) return;
    setState(() {
      _searching = false;
      _discovered = rooms;
      if (rooms.isEmpty) {
        _error =
            'No rooms found automatically. That is common on hotspots — '
            'enter the host IP address and room code manually below.';
      }
    });
  }

  Future<void> _join() async {
    final name = _nameController.text.trim();
    final address = _addressController.text.trim();
    final code = _codeController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter your name first.');
      return;
    }
    if (address.isEmpty) {
      setState(() => _error = 'Enter the host IP address.');
      return;
    }
    if (!RoomProtocol.isValidRoomCode(code)) {
      setState(() => _error = 'Enter the 4-character room code.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _status = null;
    });
    final client = RoomClient();
    try {
      await client.join(hostAddress: address, roomCode: code, name: name);
    } on RoomJoinException catch (e) {
      await client.dispose();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
      return;
    }
    if (!mounted) {
      await client.dispose();
      return;
    }
    setState(() {
      _client = client;
      _players = client.players;
      _busy = false;
    });
    await AppSettings.instance.load();
    _playersSub = client.playersStream.listen((players) {
      final myTurn = client.mustAct || client.canVote;
      if (myTurn && !_wasMyTurn && AppSettings.instance.haptics) {
        HapticFeedback.mediumImpact();
      }
      _wasMyTurn = myTurn;
      if (mounted) setState(() => _players = players);
    });
    _statusSub = client.statusStream.listen((status) {
      if (mounted) setState(() => _status = status);
    });
  }

  Future<void> _leave() async {
    await _playersSub?.cancel();
    await _statusSub?.cancel();
    await _client?.dispose();
    if (!mounted) return;
    setState(() {
      _client = null;
      _players = const [];
      _status = null;
      _ready = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final client = _client;

    return Scaffold(
      appBar: AppBar(
        title: const Text('JOIN GAME'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.white,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (client == null) ...[
                      VintageFrame(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            RoomTextField(
                              controller: _nameController,
                              label: 'YOUR NAME',
                              hint: 'e.g. Kaleab',
                              textCapitalization: TextCapitalization.words,
                              maxLength: 24,
                            ),
                            const SizedBox(height: 16),
                            MenuButton(
                              label: _searching
                                  ? 'Searching…'
                                  : 'Search for Rooms',
                              onPressed: _searching ? null : _search,
                            ),
                            if (_discovered.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              for (final room in _discovered)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    room.roomName,
                                    style: textTheme.bodyMedium,
                                  ),
                                  subtitle: Text(
                                    'Host: ${room.hostName} · '
                                    '${room.playerCount} player(s) · '
                                    '${room.hostAddress}',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.white.withValues(
                                        alpha: 0.6,
                                      ),
                                    ),
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right,
                                    color: AppColors.crimson,
                                  ),
                                  onTap: () => setState(
                                    () => _addressController.text =
                                        room.hostAddress,
                                  ),
                                ),
                            ],
                            const SizedBox(height: 16),
                            RoomTextField(
                              controller: _addressController,
                              label: 'HOST IP ADDRESS',
                              hint: 'e.g. 192.168.1.20',
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 16),
                            RoomTextField(
                              controller: _codeController,
                              label: 'ROOM CODE',
                              hint: 'e.g. K7QX',
                              textCapitalization: TextCapitalization.characters,
                              maxLength: 4,
                            ),
                            const SizedBox(height: 20),
                            MenuButton(
                              label: _busy ? 'Joining…' : 'Join Room',
                              primary: true,
                              onPressed: _busy ? null : _join,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Both phones must be on the same Wi-Fi or hotspot. '
                        'No internet needed.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.white.withValues(alpha: 0.6),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ] else ...[
                      VintageFrame(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Text(
                              (client.roomName ?? 'MAFIA Room').toUpperCase(),
                              style: textTheme.titleMedium?.copyWith(
                                fontFamily: 'serif',
                                letterSpacing: 3,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            const DiamondOrnament(),
                            const SizedBox(height: 12),
                            Text(
                              'You are in. Waiting for the host…',
                              style: textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      PlayerList(players: _players),
                      const SizedBox(height: 16),
                      ConfigSummary(
                        config: client.config,
                        playerCount: _players.length,
                      ),
                      const SizedBox(height: 16),
                      MenuButton(
                        label: _ready ? 'Ready ✓' : 'I am Ready',
                        primary: true,
                        onPressed: () {
                          setState(() => _ready = !_ready);
                          client.sendReady(_ready);
                        },
                      ),
                      if (client.role != null) ...[
                        const SizedBox(height: 16),
                        RoleRevealCard(
                          playerName: _nameController.text.trim(),
                          role: client.role!,
                          teammates: client.teammates,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Follow the night announcements below.',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.white.withValues(alpha: 0.6),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      if (client.gameStarted) ...[
                        const SizedBox(height: 16),
                        NightPanel(
                          announcement: client.announcement,
                          mustAct: client.mustAct,
                          myRole: client.role,
                          players: _players,
                          myPlayerId: client.playerId,
                          isDay: client.phase == 'day',
                          mafiaChoices: client.mafiaChoices,
                          detectiveResult: client.detectiveResult,
                          onAction: client.sendNightAction,
                        ),
                      ],
                      if (client.gameStarted && client.phase == 'day') ...[
                        const SizedBox(height: 16),
                        VotingPanel(
                          players: _players,
                          myPlayerId: client.playerId,
                          votingOpen: client.votingOpen,
                          dayResolved: client.dayResolved,
                          candidateIds: client.candidateIds,
                          canVote: client.canVote,
                          votedCount: client.votedCount,
                          eligibleCount: client.eligibleVoterIds.length,
                          publicVotes: client.publicVotes,
                          voteCounts: client.voteCounts,
                          voteOutcome: client.voteOutcome,
                          onVote: (targetId) =>
                              setState(() => client.sendVote(targetId)),
                        ),
                      ],
                      if (client.isGameOver) ...[
                        const SizedBox(height: 16),
                        GameOverPanel(
                          winner: client.winner,
                          revealedRoles: client.revealedRoles,
                        ),
                      ] else if (client.gameStarted && !client.amAlive) ...[
                        const SizedBox(height: 16),
                        const SpectatorBanner(),
                      ],
                      const SizedBox(height: 12),
                      MenuButton(label: 'Leave Room', onPressed: _leave),
                    ],
                    if (_status != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _status!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.crimson,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.crimson,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
