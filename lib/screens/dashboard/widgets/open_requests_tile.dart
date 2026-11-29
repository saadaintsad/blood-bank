import 'package:flutter/material.dart';

import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';

/// The donor's shortcut to Open Requests in their district.
class OpenRequestsTile extends StatelessWidget {
  const OpenRequestsTile({
    super.key,
    required this.district,
    required this.onTap,
  });

  final String district;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        leading: const Icon(
          Icons.volunteer_activism_outlined,
          color: AppColors.primary,
        ),
        title: Text('Open Requests in $district'),
        subtitle: const Text('Requests your blood group can give to first'),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
