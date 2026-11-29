import 'package:flutter/material.dart';

import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../widgets/app_button.dart';

/// Shown to users who aren't donors, where donors see their donor section
/// (walkthrough Scene 9).
class BecomeDonorCard extends StatelessWidget {
  const BecomeDonorCard({super.key, required this.onRegister});

  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: AppSizes.minTouchTarget,
                  height: AppSizes.minTouchTarget,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.volunteer_activism_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text('Become a Donor', style: textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            Text(
              'Your name and number are already filled in. Add your blood '
              'group and area, and seekers in your district can find you. '
              'You keep this same account.',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Register as Donor',
              variant: AppButtonVariant.outlined,
              onPressed: onRegister,
            ),
          ],
        ),
      ),
    );
  }
}
