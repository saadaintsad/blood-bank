import 'package:flutter/material.dart';

import '../../../models/donation.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../utils/date_format.dart';

/// One row in the donation history: date, place, note and where the entry
/// came from (registration, Reddify, or added by the donor).
class DonationTile extends StatelessWidget {
  const DonationTile({super.key, required this.donation});

  final Donation donation;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final place = donation.place;
    final note = donation.note;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.badge),
            ),
            child: const Icon(
              Icons.event_available_outlined,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(formatDate(donation.date), style: textTheme.titleMedium),
                Text(
                  place ?? 'Place not added',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
                if (note != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(note, style: textTheme.bodyMedium),
                ],
                const SizedBox(height: AppSpacing.xs),
                Text(donation.source.label, style: textTheme.labelSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
