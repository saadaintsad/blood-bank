import 'package:flutter/material.dart';

import '../theme/spacing.dart';

/// The app's loading state: a spinner centred with room above and below.
///
/// Every list and detail screen shows this while its provider loads, so
/// loading looks the same everywhere.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
      // Semantics: screen readers announce "Loading" instead of nothing.
      child: Center(
        child: CircularProgressIndicator(semanticsLabel: 'Loading'),
      ),
    );
  }
}
