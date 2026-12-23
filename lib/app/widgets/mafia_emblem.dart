import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// MAFIA emblem: a serif "M" inside nested rotated squares (diamonds).
///
/// Drawn with widgets so Sprint 2 needs no image assets. Real artwork can
/// replace this in a later polish pass without changing call sites.
class MafiaEmblem extends StatelessWidget {
  const MafiaEmblem({super.key, this.size = 120});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'MAFIA emblem',
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.rotate(
              angle: 0.785398,
              child: Container(
                width: size * 0.68,
                height: size * 0.68,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.crimson, width: 1.5),
                ),
              ),
            ),
            Transform.rotate(
              angle: 0.785398,
              child: Container(
                width: size * 0.56,
                height: size * 0.56,
                decoration: BoxDecoration(
                  color: AppColors.black,
                  border: Border.all(color: AppColors.darkRed),
                ),
              ),
            ),
            Text(
              'M',
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: size * 0.42,
                color: AppColors.white,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
