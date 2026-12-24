import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';

import '../core/theme/app_colors.dart';
import '../networking/host_room_server.dart';
import '../networking/room_protocol.dart';
import 'widgets/lobby_widgets.dart';
import 'widgets/menu_button.dart';
import 'widgets/game_over_panel.dart';
import 'widgets/night_panel.dart';
import 'widgets/voting_panel.dart';
import 'widgets/role_card.dart';
import 'widgets/room_widgets.dart';
import 'widgets/vintage_frame.dart';

/// Sprint 3: create a local room and wait for players to join.
///
/// Lobby readiness and game configuration arrive in Sprint 4; this screen
/// proves hosting, the room code, and the live public player list.
class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final _hostNameController = TextEditingController();
  final _roomNameController = TextEditingController(text: 'MAFIA Room');
  HostRoomServer? _server;
  List<String> _addresses = const [];
  List<RoomPlayer> _players = const [];
  StreamSubscription<List<RoomPlayer>>? _subscription;
  final _announcer = Announcer();
  bool _wasHostTurn = false;
  String? _error;
  bool _starting = false;

  @override
  void dispose() {
    _subscription?.cancel();
    _server?.stop();
    _hostNameController.dispose();
    _roomNameController.dispose();
    super.dispose();
  }

  Future<void> _createRoom() async {
    final hostName = _hostNameController.text.trim();
    final roomName = _roomNameController.text.trim();
    if (hostName.isEmpty) {
      setState(() => _error = 'Enter your name first.');
      return;
    }
    setState(() {
      _starting = true;
      _error = null;
    });
    final server = HostRoomServer(
      roomName: roomName.isEmpty ? 'MAFIA Room' : roomName,
      hostName: hostName,
    );
    try {
      await server.start();
    } on SocketException {
      setState(() {
        _starting = false;
        _error =
            'Could not start the room. Another room may already be '
            'running on this phone.';
      });
      return;
    }
    if (!mounted) {
      await server.stop();
      return;
    }
    // Show the room immediately; IP addresses load in the background
    // (listing network interfaces can be slow on some phones).
    setState(() {
      _server = server;
      _players = server.players;
      _starting = false;
    });
    localIpv4Addresses()
        .timeout(const Duration(seconds: 5), onTimeout: () => const [])
        .then((addresses) {
          if (mounted && _server == server) {
            setState(() => _addresses = addresses);
          }
        });
    await AppSettings.instance.load();
    _subscription = server.playersStream.listen((players) {
      // Host phone narrates public announcements aloud.
      _announcer.announce(server.announcement);
      final hostTurn = server.hostMustAct || server.hostCanVote;
      if (hostTurn && !_wasHostTurn && AppSettings.instance.haptics) {
        HapticFeedback.mediumImpact();
      }
      _wasHostTurn = hostTurn;
      if (mounted) setState(() => _players = players);
    });
  }

  Future<void> _stopRoom() async {
    await _subscription?.cancel();
    await _server?.stop();
    if (!mounted) return;
    setState(() {
      _server = null;
      _players = const [];
      _addresses = const [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final server = _server;

    return Scaffold(
      appBar: AppBar(
        title: const Text('CREATE GAME'),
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
                    if (server == null) ...[
                      VintageFrame(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            RoomTextField(
                              controller: _hostNameController,
                              label: 'YOUR NAME',
                              hint: 'e.g. Kaleab',
                              textCapitalization: TextCapitalization.words,
                              maxLength: 24,
                            ),
                            const SizedBox(height: 16),
                            RoomTextField(
                              controller: _roomNameController,
                              label: 'ROOM NAME',
                              textCapitalization: TextCapitalization.words,
                              maxLength: 32,
                            ),
                            const SizedBox(height: 20),
                            MenuButton(
                              label: _starting ? 'Creating…' : 'Create Room',
                              primary: true,
                              onPressed: _starting ? null : _createRoom,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Friends join over the same Wi-Fi or your hotspot. '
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
                              server.roomName.toUpperCase(),
                              style: textTheme.titleMedium?.copyWith(
                                fontFamily: 'serif',
                                letterSpacing: 3,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'ROOM CODE',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.white.withValues(alpha: 0.6),
                                letterSpacing: 3,
                              ),
                            ),
                            Text(
                              server.roomCode,
                              style: textTheme.displayMedium?.copyWith(
                                color: AppColors.crimson,
                                letterSpacing: 10,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const DiamondOrnament(),
                            const SizedBox(height: 12),
                            if (_addresses.isEmpty)
                              Text(
                                'No local network address found. Connect to '
                                'Wi-Fi or turn on your hotspot, then '
                                'recreate the room.',
                                style: textTheme.bodyMedium,
                                textAlign: TextAlign.center,
                              )
                            else
                              Text(
                                'Friends can join at:\n'
                                '${_addresses.join('\n')}',
                                style: textTheme.bodyMedium,
                                textAlign: TextAlign.center,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      PlayerList(players: _players),
                      const SizedBox(height: 16),
                      VintageFrame(
                        padding: const EdgeInsets.all(20),
                        child: ConfigControls(
                          config: server.config,
                          playerCount: _players.length,
                          onChanged: (config) =>
                              setState(() => server.updateConfig(config)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      MenuButton(
                        label: _players.first.isReady
                            ? 'Ready ✓'
                            : 'I am Ready',
                        primary: true,
                        onPressed: () => setState(
                          () => server.setHostReady(!_players.first.isReady),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        server.canStart
                            ? 'Everyone is ready — start when you are.'
                            : server.startProblems.join('\n'),
                        style: textTheme.bodySmall?.copyWith(
                          color: server.canStart
                              ? AppColors.crimson
                              : AppColors.white.withValues(alpha: 0.6),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      MenuButton(
                        label: server.isStarted ? 'Game Started' : 'Start Game',
                        primary: true,
                        onPressed: server.canStart && !server.isStarted
                            ? () => setState(() => server.startGame())
                            : null,
                      ),
                      if (server.hostRole != null) ...[
                        const SizedBox(height: 16),
                        RoleRevealCard(
                          playerName: server.hostName,
                          role: server.hostRole!,
                          teammates: server.hostTeammates,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Roles sent privately to each phone.',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.white.withValues(alpha: 0.6),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (server.isStarted) ...[
                        const SizedBox(height: 16),
                        NightPanel(
                          announcement: server.announcement,
                          mustAct: server.hostMustAct,
                          myRole: server.hostRole,
                          players: _players,
                          myPlayerId: 'host',
                          isDay: server.phase == 'day',
                          mafiaChoices: server.mafiaChoicesByName,
                          detectiveResult: server.hostDetectiveResult == null
                              ? null
                              : server.hostDetectiveResult!
                              ? 'Your target is Mafia.'
                              : 'Your target is not Mafia.',
                          onAction: (targetId) {
                            final error = server.submitHostAction(targetId);
                            setState(() => _error = error);
                          },
                        ),
                      ],
                      if (server.isStarted && server.phase == 'day') ...[
                        const SizedBox(height: 16),
                        VotingPanel(
                          players: _players,
                          myPlayerId: 'host',
                          votingOpen: server.votingOpen,
                          dayResolved: server.dayResolved,
                          candidateIds: server.candidateIds,
                          canVote: server.hostCanVote,
                          votedCount: server.votedCount,
                          eligibleCount: server.eligibleVoterIds.length,
                          isHost: true,
                          publicVotes: server.publicVotesByName,
                          voteCounts: server.visibleVoteCountsByName,
                          voteOutcome: server.voteOutcomeText,
                          onStartVoting: () =>
                              setState(() => server.startVoting()),
                          onBeginNight: () =>
                              setState(() => server.beginNextNight()),
                          onVote: (targetId) {
                            final error = server.submitHostVote(targetId);
                            setState(() => _error = error);
                          },
                        ),
                      ],
                      if (server.isGameOver) ...[
                        const SizedBox(height: 16),
                        GameOverPanel(
                          winner: server.winner?.name,
                          revealedRoles: server.revealedRolesByName,
                          isHost: true,
                          onPlayAgain: () =>
                              setState(() => server.resetToLobby()),
                        ),
                      ] else if (server.isStarted &&
                          !_players
                              .where((p) => p.id == 'host')
                              .first
                              .isAlive) ...[
                        const SizedBox(height: 16),
                        const SpectatorBanner(),
                      ],
                      const SizedBox(height: 16),
                      MenuButton(label: 'Close Room', onPressed: _stopRoom),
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
