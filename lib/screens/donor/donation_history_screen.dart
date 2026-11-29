import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/donation_history_provider.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../utils/app_routes.dart';
import '../../utils/date_format.dart';
import '../../widgets/app_button.dart';
import '../../widgets/message_panel.dart';
import 'widgets/donation_tile.dart';

/// Donation history: every donation the donor has recorded, newest first,
/// with the total ("Availability and eligibility" in docs/requirements.md).
///
/// Layout only. The state lives in DonationHistoryProvider (made in
/// app.dart).
class DonationHistoryScreen extends StatelessWidget {
  const DonationHistoryScreen({super.key});

  /// Opens Add donation and reloads the list if one was saved.
  Future<void> _addDonation(BuildContext context) async {
    final history = context.read<DonationHistoryProvider>();
    final added = await Navigator.pushNamed(context, AppRoutes.addDonation);
    if (added == true) history.load();
  }

  @override
  Widget build(BuildContext context) {
    final history = context.watch<DonationHistoryProvider>();
    final showBottomButton =
        !history.isLoading &&
        history.errorMessage == null &&
        history.donations.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Donation history')),
      body: RefreshIndicator(
        onRefresh: history.load,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [_buildBody(context, history)],
        ),
      ),
      // The main action stays in reach at the bottom while the list
      // scrolls. The empty state has its own button instead.
      bottomNavigationBar: showBottomButton
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: AppButton(
                  label: 'Add donation',
                  icon: Icons.add,
                  onPressed: () => _addDonation(context),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildBody(BuildContext context, DonationHistoryProvider history) {
    if (history.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final error = history.errorMessage;
    if (error != null) {
      return MessagePanel(
        icon: Icons.cloud_off_outlined,
        title: error,
        action: AppButton(
          label: 'Try again',
          icon: Icons.refresh,
          variant: AppButtonVariant.outlined,
          onPressed: history.load,
        ),
      );
    }

    final donations = history.donations;
    if (donations.isEmpty) {
      return MessagePanel(
        icon: Icons.event_note_outlined,
        title: 'No donations recorded yet',
        message:
            'When you give blood, add it here. Answering Yes to "Did you '
            'donate?" adds it for you.',
        action: AppButton(
          label: 'Add donation',
          icon: Icons.add,
          onPressed: () => _addDonation(context),
        ),
      );
    }

    final textTheme = Theme.of(context).textTheme;
    final total = history.totalDonations;
    final last = history.lastDonationDate!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          total == 1 ? '1 donation' : '$total donations',
          style: textTheme.headlineSmall,
        ),
        Text(
          'Last donation on ${formatDate(last)}',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.inkMuted),
        ),
        const SizedBox(height: AppSpacing.md),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < donations.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                DonationTile(donation: donations[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
