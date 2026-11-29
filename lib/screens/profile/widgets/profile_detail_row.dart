import 'package:flutter/material.dart';

import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';

/// One line of the Profile screen: an icon, a label, the value, and up to
/// two short notes underneath:
///
/// - [visibility]: who else can see it, e.g. "Private".
/// - [lockedReason]: why it can't be edited. Locked rows also get a lock
///   icon on the right.
class ProfileDetailRow extends StatelessWidget {
  const ProfileDetailRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.visibility,
    this.lockedReason,
  });

  final IconData icon;
  final String label;

  /// Usually a Text; the blood group row passes a BloodGroupBadge.
  final Widget value;

  final String? visibility;
  final String? lockedReason;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visibility = this.visibility;
    final lockedReason = this.lockedReason;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.inkMuted),
          const SizedBox(width: AppSpacing.sm + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: textTheme.bodySmall),
                const SizedBox(height: 2),
                value,
                if (visibility != null)
                  _Note(icon: Icons.visibility_outlined, text: visibility),
                if (lockedReason != null)
                  _Note(icon: Icons.info_outline, text: lockedReason),
              ],
            ),
          ),
          if (lockedReason != null)
            // Semantics gives screen readers words for the icon.
            Semantics(
              label: "Can't be changed",
              child: const Icon(
                Icons.lock_outline,
                size: 18,
                color: AppColors.inkMuted,
              ),
            ),
        ],
      ),
    );
  }
}

/// A small icon and grey text under a value.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 14, color: AppColors.inkMuted),
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          // Expanded lets long text wrap instead of overflowing.
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
