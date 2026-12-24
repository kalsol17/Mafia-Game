import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import 'create_room_screen.dart';
import 'join_room_screen.dart';
import 'pass_phone_screen.dart';
import 'rules_screen.dart';
import 'settings_screen.dart';
import 'widgets/mafia_emblem.dart';
import 'widgets/menu_button.dart';
import 'widgets/vintage_frame.dart';

/// Home screen with all game modes and settings.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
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
                    const MafiaEmblem(size: 96),
                    const SizedBox(height: 20),
                    Text(
                      'MAFIA',
                      style: textTheme.displaySmall?.copyWith(
                        letterSpacing: 10,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    const DiamondOrnament(),
                    const SizedBox(height: 12),
                    Text(
                      'A local party game for friends in the same room.\n'
                      'No internet. No accounts. Trust no one.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.white.withValues(alpha: 0.72),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    VintageFrame(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          MenuButton(
                            label: 'Create Game',
                            primary: true,
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const CreateRoomScreen(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          MenuButton(
                            label: 'Join Game',
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const JoinRoomScreen(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          MenuButton(
                            label: 'Pass the Phone',
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const PassPhoneScreen(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          MenuButton(
                            label: 'How to Play',
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const RulesScreen(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          MenuButton(
                            label: 'Settings',
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const SettingsScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Trust no one.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.white.withValues(alpha: 0.45),
                        letterSpacing: 1.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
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
