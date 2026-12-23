import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Thin double-border vintage frame with diamond corners.
///
/// Used on splash, home, and later on role cards and victory screens.
/// Gameplay screens should stay clean and use this sparingly.
class VintageFrame extends StatelessWidget {
  const VintageFrame({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(border: Border.all(color: AppColors.darkRed)),
      child: Container(
        padding: padding ?? const EdgeInsets.all(24),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.crimson.withValues(alpha: 0.55)),
        ),
        child: child,
      ),
    );
  }
}

/// Small crimson diamond ornament used as a divider accent.
class DiamondOrnament extends StatelessWidget {
  const DiamondOrnament({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 40, height: 1, color: AppColors.darkRed),
        const SizedBox(width: 10),
        Transform.rotate(
          angle: 0.785398, // 45 degrees
          child: Container(width: 7, height: 7, color: AppColors.crimson),
        ),
        const SizedBox(width: 10),
        Container(width: 40, height: 1, color: AppColors.darkRed),
      ],
    );
  }
}
