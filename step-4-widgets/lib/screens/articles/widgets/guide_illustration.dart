import 'package:flutter/material.dart';

import '../../../models/enums.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';

/// The picture for one donation guide tip: a big icon on a soft crimson
/// tile, with a small round badge in the corner (a tick for "do", a cross
/// for "avoid").
///
/// It is built from widgets, not an image file, so it needs no network and
/// stays sharp on every screen. The tip's text label (DO / AVOID) sits
/// next to it, so the badge colour is never the only clue.
class GuideIllustration extends StatelessWidget {
  const GuideIllustration({
    super.key,
    required this.icon,
    required this.advice,
  });

  final IconData icon;
  final GuideAdvice advice;

  /// The tile is a square this many dp wide.
  static const double size = 64;

  @override
  Widget build(BuildContext context) {
    final isDo = advice == GuideAdvice.doThis;

    // The card around this already has a text description, so screen
    // readers skip the picture.
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        // Stack puts the badge on top of the tile. clipBehavior.none lets
        // the badge hang a little over the tile's corner.
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppRadius.field),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(icon, size: 34, color: AppColors.primary),
            ),
            Positioned(
              right: -6,
              bottom: -6,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isDo ? AppColors.ink : AppColors.error,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 2),
                ),
                child: Icon(
                  isDo ? Icons.check : Icons.close,
                  size: 14,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
