import 'package:flutter/material.dart';

import '../../theme/spacing.dart';
import 'widgets/edit_profile_form.dart';

/// Edit profile: change your name, and as a donor your district, area and
/// extra location details.
///
/// Layout only. The form is EditProfileForm; its state lives in
/// EditProfileProvider (made in app_pages.dart).
class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(AppSpacing.md),
        child: EditProfileForm(),
      ),
    );
  }
}
