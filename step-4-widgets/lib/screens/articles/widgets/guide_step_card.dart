import 'package:flutter/material.dart';

import '../../../models/guide_step.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import 'guide_illustration.dart';

/// One tip in the donation guide: the picture on the left, then a DO or
/// AVOID label, the tip's title and a sentence of explanation.
class GuideStepCard extends StatelessWidget {
  const GuideStepCard({super.key, required this.step});

  final GuideStep step;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // One sentence for screen readers, e.g. "Do: Drink plenty of water.
    // Have extra water ...". MergeSemantics joins the card's texts into
    // a single item instead of several.
    return MergeSemantics(
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GuideIllustration(icon: step.icon, advice: step.advice),
              const SizedBox(width: AppSpacing.md + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.advice.label,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(step.title, style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(step.description, style: textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
