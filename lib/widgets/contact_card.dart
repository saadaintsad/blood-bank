import 'package:flutter/material.dart';

import '../theme/spacing.dart';
import 'contact_buttons.dart';
import 'privacy_note.dart';

/// A card with a phone number, Call / SMS buttons and a note saying why
/// the viewer may see the number.
///
/// Used for a donor's number on Donor details and the seeker's number on
/// Request details.
class ContactCard extends StatelessWidget {
  const ContactCard({
    super.key,
    required this.title,
    required this.phone,
    required this.reason,
  });

  /// e.g. "Contact" or "Seeker's contact".
  final String title;

  /// The number, as 01XXXXXXXXX.
  final String phone;

  /// Why this number is shown, e.g. "You see this number because ...".
  final String reason;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md + 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(phone, style: textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.md),
            ContactButtons(phone: phone),
            PrivacyNote(reason),
          ],
        ),
      ),
    );
  }
}
