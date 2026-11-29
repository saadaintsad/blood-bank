import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../../widgets/hero_donor_card.dart';

/// Picks the right hero card for who is looking at Home:
/// - logged out → example card
/// - logged-in non-donor → "not a donor yet" (text only)
/// - donor → their own blood group and status
class HomeDonorCard extends StatelessWidget {
  const HomeDonorCard({super.key});

  @override
  Widget build(BuildContext context) {
    // watch: rebuild when the user logs in or out, registers, or the
    // profile is refreshed after the Dashboard.
    final auth = context.watch<AuthProvider>();
    final profile = auth.donorProfile;

    if (!auth.isLoggedIn) return const HeroDonorCard.example();

    if (profile == null) {
      // Plain text: the Register as Donor button is right below.
      return const HeroDonorCard.notDonor();
    }

    return HeroDonorCard.donor(
      bloodGroup: profile.bloodGroup,
      location: '${profile.area}, ${profile.district}',
      status: auth.donorStatus!,
      daysUntilAvailable: auth.daysUntilAvailable,
    );
  }
}
