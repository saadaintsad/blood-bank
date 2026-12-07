import 'package:flutter/material.dart';

import '../../../models/enums.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../widgets/section_header.dart';
import '../articles_content.dart';
import 'guide_step_card.dart';

/// The Donation guide tab: what to do and avoid before and after giving
/// blood, each tip with its own picture.
///
/// Fixed text, so it needs no provider and works without internet.
class GuideTab extends StatelessWidget {
  const GuideTab({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, size: 20, color: AppColors.inkMuted),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(guideDisclaimer, style: textTheme.bodyMedium)),
          ],
        ),
        // Two groups, in the order of the GuidePhase enum: before, after.
        for (final phase in GuidePhase.values) ...[
          SectionHeader(title: phase.label),
          for (final step in donationGuide.where((s) => s.phase == phase)) ...[
            GuideStepCard(step: step),
            const SizedBox(height: AppSpacing.sm + 4),
          ],
        ],
      ],
    );
  }
}
