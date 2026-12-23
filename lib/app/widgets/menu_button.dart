import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Full-width gothic menu button for the home screen.
///
/// A null [onPressed] renders the item visibly disabled; pair it with a
/// [badge] such as "Sprint 3" so unfinished features are never fake buttons.
class MenuButton extends StatelessWidget {
  const MenuButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.badge,
    this.primary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? badge;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = enabled
        ? AppColors.white
        : AppColors.white.withValues(alpha: 0.38);

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: foreground,
        backgroundColor: primary && enabled
            ? AppColors.darkRed.withValues(alpha: 0.35)
            : Colors.transparent,
        side: BorderSide(
          color: enabled ? AppColors.crimson : AppColors.darkRed,
        ),
        shape: const RoundedRectangleBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 16,
                letterSpacing: 3,
                color: foreground,
              ),
            ),
          ),
          if (badge != null)
            Text(
              badge!,
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.5,
                color: AppColors.crimson.withValues(alpha: 0.85),
              ),
            ),
        ],
      ),
    );
  }
}
