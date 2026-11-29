import 'package:flutter/material.dart';

import '../../../models/donor.dart';
import '../../../models/user.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../widgets/blood_group_badge.dart';
import '../../../widgets/initial_avatar.dart';
import '../../../widgets/overlap_band.dart';
import '../../../widgets/raised_card.dart';

/// The top of the Profile screen: the crimson band with the user's card
/// overlapping its lower edge (the app's signature layout). Donors get
/// the large blood group stamp, everyone else an initial-letter avatar.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.user, this.profile});

  final AppUser user;

  /// The donor profile, or null for users who aren't donors.
  final DonorProfile? profile;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final donor = profile;

    return OverlapBand(
      child: RaisedCard(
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
                  if (donor != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${donor.area}, ${donor.district}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
