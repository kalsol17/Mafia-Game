import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import 'splash_screen.dart';

/// Root widget for MAFIA.
///
/// Sprint 2: splash screen, home screen, and visual identity. Rooms and
/// gameplay arrive in later, approved sprints.
class MafiaApp extends StatelessWidget {
  const MafiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MAFIA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: const SplashScreen(),
    );
  }
}
