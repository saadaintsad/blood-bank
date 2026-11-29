import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/dashboard_provider.dart';
import '../../../providers/main_tab_provider.dart';
import '../../../theme/spacing.dart';
import '../../../utils/app_routes.dart';
import '../../../utils/navigation.dart';
import '../dashboard_navigation.dart';
import 'availability_card.dart';
import 'donor_stats_card.dart';
import 'open_requests_tile.dart';

/// What only donors see on the Dashboard: availability, donations and the
/// Open Requests shortcut ("Dashboard, donors also see" in
/// docs/requirements.md). The "Did you donate?" questions are a separate
/// widget (donate_question_list.dart), because they go higher up.
class DonorSection extends StatelessWidget {
  const DonorSection({super.key});

  Future<void> _setAvailable(BuildContext context, bool available) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<DashboardProvider>().setAvailable(
      available,
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          error ??
              (available
                  ? "You're available to donate again."
                  : "You're set to Not available. Take care!"),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    final profile = dashboard.profile!;
    const gap = SizedBox(height: AppSpacing.sm + 4);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AvailabilityCard(
          status: dashboard.status!,
          daysUntilAvailable: dashboard.daysUntilAvailable,
          isSwitchedOn: dashboard.isSwitchedOn,
          isHiddenUntilAnswered: dashboard.isHiddenUntilAnswered,
          onChanged: dashboard.isSavingAvailability
              ? null
              : (value) => _setAvailable(context, value),
        ),
        gap,
        DonorStatsCard(
          totalDonations: dashboard.totalDonations,
          lastDonationDate: dashboard.lastDonationDate,
          onOpenHistory: () =>
              openFromDashboard(context, AppRoutes.donationHistory),
          onAddDonation: () =>
              openFromDashboard(context, AppRoutes.addDonation),
        ),
        gap,
        OpenRequestsTile(
          district: profile.district,
          onTap: () => showTab(
            context,
            AppTab.requests,
            requestsView: RequestsView.open,
          ),
        ),
      ],
    );
  }
}
