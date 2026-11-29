import 'package:flutter/material.dart';

import '../../../models/enums.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../widgets/status_chip.dart';

/// The donor's status (Green / Yellow / Red) and the switch to take a
/// break ("Availability and eligibility" in docs/requirements.md).
class AvailabilityCard extends StatelessWidget {
  const AvailabilityCard({
    super.key,
    required this.status,
    required this.daysUntilAvailable,
    required this.isSwitchedOn,
    required this.onChanged,
    this.isHiddenUntilAnswered = false,
  });

  /// The status today.
  final DonorStatus status;

  /// Days left while Yellow.
  final int daysUntilAvailable;

  /// False when the donor chose Not available (Red).
  final bool isSwitchedOn;

  /// True while a "Did you donate?" question waits for an answer, which
  /// hides the donor from Find Blood for now.
  final bool isHiddenUntilAnswered;

  /// Called with the new switch value. Null disables the switch (while
  /// saving).
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final days = daysUntilAvailable == 1 ? '1 day' : '$daysUntilAvailable days';

    // A record: two values returned together from one switch.
    final (String? chipLabel, String usualExplanation) = switch (status) {
      DonorStatus.available => (
        null,
        'You appear in Find Blood and get alerts for requests you can '
            'give to.',
      ),
      DonorStatus.recentlyDonated => (
        'Available in $days',
        'Thank you for donating. You still appear in Find Blood, but get '
            'no request alerts until you can give again.',
      ),
      DonorStatus.notAvailable => (
        null,
        "You're hidden from Find Blood and get no request alerts. Switch "
            'back on when you are ready.',
      ),
    };

    // Red already says "hidden"; Green and Yellow need the extra reason.
    final explanation =
        isHiddenUntilAnswered && status != DonorStatus.notAvailable
        ? "For now you're hidden from Find Blood, until you answer "
              '"Did you donate?" above (at most 24 hours).'
        : usualExplanation;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Wrap puts the chip under the title on very narrow screens.
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Your status', style: textTheme.titleMedium),
                StatusChip(status: status, label: chipLabel),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              explanation,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(),
            // SwitchListTile: a whole row that toggles a Switch, so the
            // tap target is the full width, not just the small switch.
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Available to donate', style: textTheme.titleSmall),
              subtitle: Text(
                isSwitchedOn
                    ? 'Turn off to take a break, e.g. during exams'
                    : 'Off: you are set to Not available',
                style: textTheme.bodySmall,
              ),
              value: isSwitchedOn,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
