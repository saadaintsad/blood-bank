import 'package:flutter/material.dart';

import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../utils/date_format.dart';
import '../../../widgets/app_button.dart';

/// Total donations and the last donation date, with links to the
/// history and Add donation.
class DonorStatsCard extends StatelessWidget {
  const DonorStatsCard({
    super.key,
    required this.totalDonations,
    required this.lastDonationDate,
    required this.onOpenHistory,
    required this.onAddDonation,
  });

  final int totalDonations;

  /// Null means "Never donated".
  final DateTime? lastDonationDate;

  final VoidCallback onOpenHistory;
  final VoidCallback onAddDonation;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final last = lastDonationDate;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Donations', style: textTheme.titleMedium),
                ),
                TextButton(
                  onPressed: onOpenHistory,
                  child: const Text('See history'),
                ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Stat(
                    value: '$totalDonations',
                    valueStyle: textTheme.displaySmall,
                    label: totalDonations == 1
                        ? 'donation in total'
                        : 'donations in total',
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _Stat(
                    value: last == null ? 'Never' : formatDate(last),
                    valueStyle: textTheme.titleLarge,
                    label: 'Last donation',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Add donation',
              icon: Icons.add,
              variant: AppButtonVariant.outlined,
              onPressed: onAddDonation,
            ),
          ],
        ),
      ),
    );
  }
}

/// A value with a small caption under it.
class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.valueStyle,
    required this.label,
  });

  final String value;
  final TextStyle? valueStyle;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: valueStyle),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.inkMuted),
        ),
      ],
    );
  }
}
