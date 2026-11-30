import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../utils/constants.dart';

/// Shown for a moment at start-up while the app checks for a saved login
/// (AuthProvider.isRestoring). A plain crimson screen with the app name,
/// so neither Home nor the tabs flash up before we know which to show.
class RestoringView extends StatelessWidget {
  const RestoringView({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppStrings.appName,
              style: textTheme.headlineMedium?.copyWith(
                color: AppColors.onPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            // Semantics gives screen readers something to say, because a
            // spinner on its own is silent.
            Semantics(
              label: 'Loading',
              child: const CircularProgressIndicator(
                color: AppColors.onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
