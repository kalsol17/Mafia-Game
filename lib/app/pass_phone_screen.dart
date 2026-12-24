import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../domain/game_config.dart';
import '../domain/player_role.dart';
import '../domain/role_assignment.dart';
import 'widgets/lobby_widgets.dart';
import 'widgets/menu_button.dart';
import 'widgets/role_card.dart';
import 'widgets/room_widgets.dart';
import 'widgets/vintage_frame.dart';

/// Pass-the-phone mode (Sprint 5): one device, no networking.
///
/// Enter player names, configure roles, then pass the phone around —
/// each player privately reveals their role and hides it before handing
/// the phone to the next player.
class PassPhoneScreen extends StatefulWidget {
  const PassPhoneScreen({super.key});

  @override
  State<PassPhoneScreen> createState() => _PassPhoneScreenState();
}

enum _Stage { setup, reveal, done }

class _PassPhoneScreenState extends State<PassPhoneScreen> {
  final _nameController = TextEditingController();
  final List<String> _names = [];
  GameConfig _config = const GameConfig();
  _Stage _stage = _Stage.setup;
  Map<String, PlayerRole> _roles = const {};
  int _revealIndex = 0;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _addPlayer() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    if (_names.length >= GameConfig.maxPlayers) {
      setState(() => _error = 'Maximum ${GameConfig.maxPlayers} players.');
      return;
    }
    if (_names.any((n) => n.toLowerCase() == name.toLowerCase())) {
      setState(() => _error = 'That name is already added.');
      return;
    }
    setState(() {
      _names.add(name);
      _nameController.clear();
      _error = null;
      _config = GameConfig.suggestedFor(_names.length)
          .copyWith(votingMode: _config.votingMode, tieRule: _config.tieRule);
    });
  }

  void _startReveal() {
    final problems = _config.validate(_names.length);
    if (problems.isNotEmpty) {
      setState(() => _error = problems.join('\n'));
      return;
    }
    setState(() {
      _roles = assignRoles(playerIds: _names, config: _config);
      _revealIndex = 0;
      _stage = _Stage.reveal;
      _error = null;
    });
  }

  List<String> _teammatesFor(String name) {
    if (_roles[name] != PlayerRole.mafia) return const [];
    return [
      for (final other in _names)
        if (other != name && _roles[other] == PlayerRole.mafia) other,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('PASS THE PHONE'),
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
                child: switch (_stage) {
                  _Stage.setup => _buildSetup(textTheme),
                  _Stage.reveal => _buildReveal(textTheme),
                  _Stage.done => _buildDone(textTheme),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSetup(TextTheme textTheme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        VintageFrame(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              RoomTextField(
                controller: _nameController,
                label: 'PLAYER NAME',
                hint: 'Add each player, one at a time',
                textCapitalization: TextCapitalization.words,
                maxLength: 24,
              ),
              const SizedBox(height: 14),
              MenuButton(label: 'Add Player', onPressed: _addPlayer),
              if (_names.isNotEmpty) ...[
                const SizedBox(height: 16),
                for (var i = 0; i < _names.length; i++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      '${i + 1}. ${_names[i]}',
                      style: textTheme.bodyMedium,
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.close, color: AppColors.crimson),
                      onPressed: () => setState(() => _names.removeAt(i)),
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        VintageFrame(
          padding: const EdgeInsets.all(20),
          child: ConfigControls(
            config: _config,
            playerCount: _names.length,
            onChanged: (config) => setState(() => _config = config),
          ),
        ),
        const SizedBox(height: 16),
        MenuButton(
          label: 'Shuffle & Reveal Roles',
          primary: true,
          onPressed: _names.length >= GameConfig.minPlayers
              ? _startReveal
              : null,
        ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Text(
            _error!,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.crimson),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  Widget _buildReveal(TextTheme textTheme) {
    final name = _names[_revealIndex];
    final isLast = _revealIndex == _names.length - 1;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'PLAYER ${_revealIndex + 1} OF ${_names.length}',
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.white.withValues(alpha: 0.6),
            letterSpacing: 3,
          ),
        ),
        const SizedBox(height: 16),
        // Key forces a fresh hidden card for each player.
        RoleRevealCard(
          key: ValueKey(name),
          playerName: name,
          role: _roles[name]!,
          teammates: _teammatesFor(name),
        ),
        const SizedBox(height: 16),
        MenuButton(
          label: isLast ? 'Done — Everyone Has a Role' : 'Hide & Pass to Next',
          onPressed: () => setState(() {
            if (isLast) {
              _stage = _Stage.done;
            } else {
              _revealIndex++;
            }
          }),
        ),
      ],
    );
  }

  Widget _buildDone(TextTheme textTheme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        VintageFrame(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                'EVERYONE HAS A ROLE',
                style: textTheme.titleMedium?.copyWith(
                  fontFamily: 'serif',
                  letterSpacing: 3,
                  color: AppColors.crimson,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Night phase arrives in Sprint 6. For now, a human '
                'narrator can run the game with these secret roles.',
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        MenuButton(
          label: 'Back to Setup',
          onPressed: () => setState(() {
            _stage = _Stage.setup;
            _roles = const {};
          }),
        ),
      ],
    );
  }
}
