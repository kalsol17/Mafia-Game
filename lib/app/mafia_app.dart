import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import 'foundation_screen.dart';

/// Root widget for MAFIA.
///
/// Sprint 1 only establishes the app shell and theme. Gameplay screens are
/// intentionally not present yet; they arrive in later, approved sprints.
class MafiaApp extends StatelessWidget {
  const MafiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MAFIA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: const FoundationScreen(),
    );
  }
}
