import 'package:flutter/material.dart';

import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';

/// A tappable row in Settings: an icon, a title and a chevron, e.g.
/// "Change password". The whole row is the tap target (at least 48 dp).
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.showChevron = true,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  /// Off for actions that don't open a screen, such as Log out.
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: Theme.of(context).textTheme.titleSmall),
      trailing: showChevron
          ? const Icon(Icons.chevron_right, color: AppColors.inkMuted)
          : null,
      onTap: onTap,
    );
  }
}
