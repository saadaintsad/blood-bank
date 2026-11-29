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
///
/// Tapping it opens the Profile screen ([onTap]).
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.user,
    this.profile,
    required this.onTap,
  });

  final AppUser user;

  /// The donor profile, or null for users who aren't donors.
  final DonorProfile? profile;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final mutedStyle = textTheme.bodyMedium?.copyWith(
      color: AppColors.inkMuted,
    );
    final donor = profile;

    return RaisedCard(
      padding: EdgeInsets.zero,
      // A see-through Material gives the InkWell a surface to draw its
      // ripple on, above the card's colour (not hidden behind it).
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md + 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildIdentity(textTheme, mutedStyle, donor),
                const SizedBox(height: AppSpacing.sm),
                const Divider(),
                _buildViewProfile(textTheme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIdentity(
    TextTheme textTheme,
    TextStyle? mutedStyle,
    DonorProfile? donor,
  ) {
    return Row(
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
    );
  }

  /// "View profile" with a chevron, so it is clear the card can be tapped.
  Widget _buildViewProfile(TextTheme textTheme) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'View profile and settings',
              style: textTheme.labelLarge?.copyWith(color: AppColors.primary),
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.primary),
        ],
      ),
    );
  }
}
