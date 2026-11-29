import 'package:flutter/material.dart';

import '../../../models/donor.dart';
import '../../../models/user.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../widgets/blood_group_badge.dart';
import '../../../widgets/initial_avatar.dart';
import '../../../widgets/raised_card.dart';

/// The user's own card at the top of the Dashboard, overlapping the
/// crimson band. Donors get the large tilted blood group stamp (its only
/// use on this screen); everyone else gets an initial-letter avatar.
class ProfileCard extends StatelessWidget {
  const ProfileCard({super.key, required this.user, this.profile});

  final AppUser user;

  /// The donor profile, or null for users who aren't donors.
  final DonorProfile? profile;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final mutedStyle = textTheme.bodyMedium?.copyWith(
      color: AppColors.inkMuted,
    );
    final donor = profile;

    return RaisedCard(
      child: Row(
        children: [
          if (donor != null)
            BloodGroupBadge(
              bloodGroup: donor.bloodGroup,
              size: BloodGroupBadgeSize.large,
            )
          else
            InitialAvatar(name: user.name),
          const SizedBox(width: AppSpacing.md + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  donor == null ? 'SEEKER ACCOUNT' : 'DONOR',
                  style: textTheme.labelSmall,
                ),
                const SizedBox(height: 2),
                Text(user.name, style: textTheme.headlineSmall),
                const SizedBox(height: 2),
                Text(user.phone, style: mutedStyle),
                if (donor != null)
                  Text('${donor.area}, ${donor.district}', style: mutedStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
