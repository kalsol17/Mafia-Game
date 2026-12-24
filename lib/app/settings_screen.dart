import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';
import '../core/theme/app_colors.dart';
import 'widgets/vintage_frame.dart';

/// Settings (Sprint 10): voice announcements and haptics, persisted.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _settings = AppSettings.instance;

  @override
  void initState() {
    super.initState();
    _settings.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('SETTINGS'),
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
                child: VintageFrame(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Voice announcements',
                          style: textTheme.bodyMedium,
                        ),
                        subtitle: Text(
                          'The host phone narrates night and day aloud.',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.white.withValues(alpha: 0.6),
                          ),
                        ),
                        value: _settings.voiceAnnouncements,
                        activeThumbColor: AppColors.crimson,
                        onChanged: (value) => setState(() {
                          _settings.voiceAnnouncements = value;
                          _settings.save();
                        }),
                      ),
                      const Divider(color: AppColors.darkRed),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('Haptics', style: textTheme.bodyMedium),
                        subtitle: Text(
                          'Vibrate when it is your turn to act or vote.',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.white.withValues(alpha: 0.6),
                          ),
                        ),
                        value: _settings.haptics,
                        activeThumbColor: AppColors.crimson,
                        onChanged: (value) => setState(() {
                          _settings.haptics = value;
                          _settings.save();
                        }),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
