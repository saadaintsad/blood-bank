import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../utils/constants.dart';
import 'app_logo.dart';

/// Dark slate footer at the bottom of Home: the logo, tagline and
/// copyright line.
///
/// It has no contact details or social links yet: Reddify has none of
/// its own, and a link that does nothing is worse than no link.
class HomeFooter extends StatelessWidget {
  const HomeFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final year = DateTime.now().year;

    return Container(
      color: AppColors.ink,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md + 4,
        AppSpacing.xl,
        AppSpacing.md + 4,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppLogo(onDark: true),
          const SizedBox(height: AppSpacing.sm),
          Text(
            AppStrings.tagline,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.onDarkMuted),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(color: AppColors.onDarkDivider),
          const SizedBox(height: AppSpacing.md),
          Text(
            '© $year ${AppStrings.appName}. Made for voluntary donors in Bangladesh.',
            style: textTheme.bodySmall?.copyWith(color: AppColors.onDarkMuted),
          ),
        ],
      ),
    );
  }
}
