import 'package:flutter/material.dart';

import '../../theme/spacing.dart';
import 'widgets/change_password_form.dart';

/// Change password, opened from Settings.
///
/// Layout only. The form is ChangePasswordForm; the change goes through
/// the app-wide AuthProvider.
class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Change password')),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(AppSpacing.md),
        child: ChangePasswordForm(),
      ),
    );
  }
}
