import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../utils/app_routes.dart';
import '../../utils/navigation.dart';
import '../../widgets/app_button.dart';
import '../../widgets/availability_switch_tile.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/message_panel.dart';
import '../../widgets/section_header.dart';
import 'widgets/settings_tile.dart';

/// Settings: for donors the alerts and availability switches; for
/// everyone Change password and Log out.
///
/// Layout only. The switches' state lives in SettingsProvider (made in
/// app_pages.dart).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Runs a switch change, reports it in a snackbar, and updates the
  /// app-wide donor profile so Home and the Dashboard agree.
  Future<void> _change(
    BuildContext context,
    Future<String?> Function() save,
    String successMessage,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final auth = context.read<AuthProvider>();
    final error = await save();
    if (error == null) await auth.refreshDonorProfile();
    messenger.showSnackBar(SnackBar(content: Text(error ?? successMessage)));
  }

  Future<void> _logOut(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Log out?',
      message: 'You can log in again with your mobile number and password.',
      confirmLabel: 'Log out',
      dismissLabel: 'Stay',
    );
    // `context.mounted` checks the screen is still open after the await.
    if (!confirmed || !context.mounted) return;
    logOutToHome(context);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.xl,
        ),
        children: [
          ..._buildDonorPart(context, settings),
          const SectionHeader(title: 'Account'),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SettingsTile(
                  icon: Icons.lock_reset,
                  title: 'Change password',
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.changePassword),
                ),
                const Divider(height: 1),
                SettingsTile(
                  icon: Icons.logout,
                  title: 'Log out',
                  showChevron: false,
                  onTap: () => _logOut(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The donor switches, or a loading / error / "become a donor" part.
  List<Widget> _buildDonorPart(
    BuildContext context,
    SettingsProvider settings,
  ) {
    if (settings.isLoading) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    final error = settings.errorMessage;
    if (error != null) {
      return [
        MessagePanel(
          icon: Icons.cloud_off_outlined,
          title: error,
          action: AppButton(
            label: 'Try again',
            icon: Icons.refresh,
            variant: AppButtonVariant.outlined,
            onPressed: settings.load,
          ),
        ),
      ];
    }

    final textTheme = Theme.of(context).textTheme;

    if (!settings.isDonor) {
      return [
        const SectionHeader(title: 'Blood request alerts'),
        Text(
          'Alerts are for donors. Register as a donor to hear about blood '
          'requests you can help with.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.sm + 4),
        AppButton(
          label: 'Register as Donor',
          variant: AppButtonVariant.outlined,
          onPressed: () =>
              Navigator.pushNamed(context, AppRoutes.donorRegistration),
        ),
      ];
    }

    const tilePadding = EdgeInsets.symmetric(horizontal: AppSpacing.md);

    return [
      const SectionHeader(title: 'As a donor'),
      Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            SwitchListTile(
              contentPadding: tilePadding,
              title: Text(
                'Receive blood request alerts',
                style: textTheme.titleSmall,
              ),
              subtitle: Text(
                'Request and emergency alerts. Separate from your '
                'availability.',
                style: textTheme.bodySmall,
              ),
              value: settings.receiveAlerts,
              onChanged: settings.isSavingAlerts
                  ? null
                  : (value) => _change(
                      context,
                      () => settings.setReceiveAlerts(value),
                      value
                          ? 'Request alerts are on.'
                          : 'Request alerts are off.',
                    ),
            ),
            const Divider(height: 1),
            AvailabilitySwitchTile(
              contentPadding: tilePadding,
              isSwitchedOn: settings.isSwitchedOn,
              onChanged: settings.isSavingAvailability
                  ? null
                  : (value) => _change(
                      context,
                      () => settings.setAvailable(value),
                      value
                          ? "You're available to donate again."
                          : "You're set to Not available. Take care!",
                    ),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: Text(
          'With alerts off you still appear in Find Blood. Turn off '
          'availability to be hidden.',
          style: textTheme.bodySmall?.copyWith(color: AppColors.inkMuted),
        ),
      ),
    ];
  }
}
