import 'package:flutter/material.dart';

import '../../theme/spacing.dart';
import 'widgets/add_donation_form.dart';

/// Add donation: a donor records a donation by hand (walkthrough Scene 7,
/// "Recording a donation" in docs/requirements.md).
///
/// Layout only. app.dart creates the AddDonationProvider. Pops with
/// `true` after saving, so the screen before can reload.
class AddDonationScreen extends StatelessWidget {
  const AddDonationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add donation')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: const [AddDonationForm()],
      ),
    );
  }
}
