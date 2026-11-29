import 'package:flutter/material.dart';

import '../../../theme/spacing.dart';
import '../../../widgets/app_button.dart';

/// Find Blood (the screen's main action, full-width red) and Post Request
/// (outlined).
class QuickActions extends StatelessWidget {
  const QuickActions({
    super.key,
    required this.onFindBlood,
    required this.onPostRequest,
  });

  final VoidCallback onFindBlood;
  final VoidCallback onPostRequest;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton(
          label: 'Find Blood',
          icon: Icons.search,
          onPressed: onFindBlood,
        ),
        const SizedBox(height: AppSpacing.sm + 4),
        AppButton(
          label: 'Post Request',
          icon: Icons.add,
          variant: AppButtonVariant.outlined,
          onPressed: onPostRequest,
        ),
      ],
    );
  }
}
