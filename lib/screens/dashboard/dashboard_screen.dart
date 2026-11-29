import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/dashboard_provider.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../utils/app_routes.dart';
import '../../utils/navigation.dart';
import '../../widgets/app_button.dart';
import '../../widgets/message_panel.dart';
import '../../widgets/section_header.dart';
import 'dashboard_navigation.dart';
import 'widgets/become_donor_card.dart';
import 'widgets/donate_question_list.dart';
import 'widgets/donor_section.dart';
import 'widgets/my_requests_summary.dart';
import 'widgets/profile_card.dart';
import 'widgets/quick_actions.dart';

/// The Dashboard: one screen for every logged-in user ("Home screen and
/// dashboard" in docs/requirements.md).
///
/// Top to bottom: the profile card on the crimson band, any "Did you
/// donate?" questions, Find Blood / Post Request, the donor section (or
/// "Become a Donor"), and My Requests.
///
/// Layout only. The state lives in DashboardProvider (made in app.dart).
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      // RefreshIndicator: pull down to load everything again.
      body: RefreshIndicator(
        onRefresh: dashboard.refresh,
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          children: [
            _buildBand(context, dashboard),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: _buildBody(context, dashboard),
            ),
          ],
        ),
      ),
    );
  }

  /// The profile card overlapping the bottom edge of the crimson band
  /// (the app's signature layout, as on Home and Login).
  Widget _buildBand(BuildContext context, DashboardProvider dashboard) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      // A gradient with two hard stops: crimson above, card stock below,
      // so the band seems to run behind the top half of the card.
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primary,
            AppColors.primary,
            AppColors.background,
            AppColors.background,
          ],
          stops: [0, 0.5, 0.5, 1],
        ),
      ),
      child: ProfileCard(user: dashboard.user, profile: dashboard.profile),
    );
  }

  Widget _buildBody(BuildContext context, DashboardProvider dashboard) {
    if (dashboard.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final error = dashboard.errorMessage;
    if (error != null) {
      return MessagePanel(
        icon: Icons.cloud_off_outlined,
        title: error,
        action: AppButton(
          label: 'Try again',
          icon: Icons.refresh,
          variant: AppButtonVariant.outlined,
          onPressed: dashboard.load,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.sm),
        if (dashboard.isDonor) const DonateQuestionList(),
        QuickActions(
          onFindBlood: () => openFromDashboard(context, AppRoutes.findBlood),
          onPostRequest: () => openFromDashboard(
            context,
            AppRoutes.postRequest,
            arguments: PostRequestOrigin.home,
          ),
        ),
        SectionHeader(title: dashboard.isDonor ? 'As a donor' : 'Give blood'),
        if (dashboard.isDonor)
          const DonorSection()
        else
          BecomeDonorCard(
            onRegister: () =>
                openFromDashboard(context, AppRoutes.donorRegistration),
          ),
        MyRequestsSummary(
          requests: dashboard.recentRequests,
          statusOf: dashboard.statusOf,
          onSeeAll: () => openFromDashboard(context, AppRoutes.myRequests),
          onOpenRequest: (request) => openFromDashboard(
            context,
            AppRoutes.requestDetails,
            arguments: request.id,
          ),
        ),
      ],
    );
  }
}
