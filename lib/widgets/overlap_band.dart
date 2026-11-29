import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';

/// The crimson band with one card overlapping its lower edge, the app's
/// signature layout (Dashboard, Profile). Put a RaisedCard in [child].
class OverlapBand extends StatelessWidget {
  const OverlapBand({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      // A gradient with two hard stops: crimson above, card stock below,
      // so the band seems to run behind the top half of the card.
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primary,
            AppColors.primary,
            AppColors.background,
            AppColors.background,
          ],
          stops: [0, 0.5, 0.5, 1],
        ),
      ),
      child: child,
    );
  }
}
