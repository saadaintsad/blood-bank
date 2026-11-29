import 'package:flutter/material.dart';

import '../../../models/donate_question.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../utils/date_format.dart';
import '../../../utils/donate_question_rules.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/blood_group_badge.dart';

/// "Did you successfully donate blood?" for one request the donor tapped
/// I'm Interested on (walkthrough Scenes 7 and 8).
class DonateQuestionCard extends StatelessWidget {
  const DonateQuestionCard({
    super.key,
    required this.question,
    required this.isPastFallback,
    required this.isBusy,
    required this.onYes,
    required this.onNo,
  });

  final DonateQuestion question;

  /// True when the 24 hours are over: the donor is back to normal, but
  /// can still answer.
  final bool isPastFallback;

  /// True while the answer is being saved.
  final bool isBusy;

  final VoidCallback onYes;
  final VoidCallback onNo;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final request = question.request;

    return Card(
      // A crimson outline marks this as the one card that needs an answer.
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BloodGroupBadge(bloodGroup: request.bloodGroup),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Did you successfully donate blood?',
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'For ${request.patientName} at ${request.hospital}, '
                        'needed on ${formatDate(request.requiredDate)}.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            Text(
              isPastFallback
                  ? "You're back to your usual status. If you did donate, "
                        'you can still tap Yes.'
                  : 'Until you answer (or for '
                        "${answerFallbackPeriod.inHours} hours), you're "
                        "hidden from Find Blood and can't respond to other "
                        'requests.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'No',
                    variant: AppButtonVariant.outlined,
                    isLoading: isBusy,
                    onPressed: onNo,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm + 4),
                Expanded(
                  child: AppButton(
                    label: 'Yes',
                    icon: Icons.check,
                    isLoading: isBusy,
                    onPressed: onYes,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
