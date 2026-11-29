import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/donor.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../theme/spacing.dart';
import '../../utils/app_routes.dart';
import '../../utils/date_format.dart';
import '../../widgets/app_button.dart';
import '../../widgets/blood_group_badge.dart';
import '../../widgets/section_header.dart';
import 'widgets/profile_detail_row.dart';
import 'widgets/profile_header.dart';

/// Profile: the user's own details, read-only, with Edit profile and
/// Settings below.
///
/// Name, district, area and extra details can be edited. Phone, blood
/// group, gender and date of birth are locked; each row says why.
/// Who can see each detail follows "Donor registration and profile" in
/// docs/requirements.md.
///
/// Layout only. The details come from the app-wide AuthProvider, so the
/// screen updates by itself after Edit profile saves.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    // Logged out while this screen was open (or opened by address).
    if (user == null) return const Scaffold();
    final profile = auth.donorProfile;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        children: [
          ProfileHeader(user: user, profile: profile),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(title: 'Your account'),
                _buildAccountCard(user, isDonor: profile != null),
                if (profile != null) ...[
                  const SectionHeader(title: 'Donor details'),
                  _buildDonorCard(profile),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Edit profile',
                  icon: Icons.edit_outlined,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.editProfile),
                ),
                const SizedBox(height: AppSpacing.sm + 4),
                AppButton(
                  label: 'Settings',
                  icon: Icons.settings_outlined,
                  variant: AppButtonVariant.outlined,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.settings),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(AppUser user, {required bool isDonor}) {
    return _DetailsCard(
      children: [
        ProfileDetailRow(
          icon: Icons.person_outline,
          label: 'Full name',
          value: Text(user.name),
        ),
        ProfileDetailRow(
          icon: Icons.phone_outlined,
          label: 'Mobile number',
          value: Text(user.phone),
          // The visibility rule from the requirements applies to donors.
          visibility: isDonor
              ? 'Shown only to users with an open blood request, while '
                    'you are available or waiting to donate again'
              : null,
          lockedReason:
              'This is your login. Changing it needs SMS verification, '
              'which comes in a later version.',
        ),
      ],
    );
  }

  Widget _buildDonorCard(DonorProfile profile) {
    final extra = profile.extraLocationDetails;

    return _DetailsCard(
      children: [
        ProfileDetailRow(
          icon: Icons.bloodtype_outlined,
          label: 'Blood group',
          value: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: BloodGroupBadge(
              bloodGroup: profile.bloodGroup,
              size: BloodGroupBadgeSize.small,
            ),
          ),
          lockedReason: 'Used to match you with patients you can give to.',
        ),
        ProfileDetailRow(
          icon: Icons.wc_outlined,
          label: 'Gender',
          value: Text(profile.gender.label),
          lockedReason: 'Sets your waiting time between donations.',
        ),
        ProfileDetailRow(
          icon: Icons.cake_outlined,
          label: 'Date of birth',
          value: Text(formatDate(profile.dateOfBirth)),
          visibility: 'Private',
          lockedReason:
              'Checked against the 18–60 age range when you '
              'registered.',
        ),
        ProfileDetailRow(
          icon: Icons.location_city_outlined,
          label: 'District and area',
          value: Text('${profile.area}, ${profile.district}'),
          visibility: 'Visible to Reddify users',
        ),
        ProfileDetailRow(
          icon: Icons.signpost_outlined,
          label: 'Extra location details',
          value: Text(extra ?? 'None added'),
          visibility: 'Private. Never shown to other users.',
        ),
      ],
    );
  }
}

/// A card with a divider between each row.
class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}
