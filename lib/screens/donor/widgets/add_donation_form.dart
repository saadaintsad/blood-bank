import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/add_donation_provider.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../utils/donation_history.dart';
import '../../../utils/field_limits.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/date_field.dart';
import '../../../widgets/labelled_field.dart';

/// The Add donation form: date (required), hospital or place and a note
/// (both optional). The answers live in AddDonationProvider.
class AddDonationForm extends StatelessWidget {
  const AddDonationForm({super.key});

  /// How far back the date picker goes. Donors are at most 60, so this
  /// covers any real donation.
  static const int _yearsBack = 50;

  Future<void> _save(BuildContext context) async {
    FocusScope.of(context).unfocus(); // Close the keyboard.
    final form = context.read<AddDonationProvider>();
    // Read these before the `await`: after it, this widget may be gone.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final donation = await form.submit();
    if (donation == null) return; // The errors are now on screen.

    messenger.showSnackBar(
      const SnackBar(content: Text('Donation added to your history.')),
    );
    navigator.pop(true); // `true` tells the screen before to reload.
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<AddDonationProvider>();
    final today = form.today;
    final error = form.errorMessage;
    const gap = SizedBox(height: AppSpacing.md);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabelledField(
                  label: 'Date of donation',
                  errorText: form.showErrors ? form.dateError : null,
                  child: DateField(
                    value: form.date,
                    firstDate: DateTime(today.year - _yearsBack),
                    lastDate: today,
                    helpText: 'Date of donation',
                    hasError: form.showErrors && form.dateError != null,
                    onChanged: form.setDate,
                  ),
                ),
                gap,
                AppTextField(
                  label: 'Hospital or place (optional)',
                  hint: 'e.g. Sample Hospital',
                  icon: Icons.local_hospital_outlined,
                  initialValue: form.place,
                  maxLength: maxPlaceLength,
                  onChanged: (value) => form.place = value,
                ),
                gap,
                AppTextField(
                  label: 'Note (optional)',
                  hint: 'Anything you want to remember',
                  initialValue: form.note,
                  maxLines: 3,
                  maxLength: maxDonationNoteLength,
                  textInputAction: TextInputAction.done,
                  onChanged: (value) => form.note = value,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Your total donations and status update straight away. After a '
          'recent donation your status shows "Available in X days" until '
          'you can give again.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.inkMuted),
        ),
        if (error != null) ...[
          gap,
          Text(
            error,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.error),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: 'Save donation',
          isLoading: form.isSaving,
          onPressed: () => _save(context),
        ),
      ],
    );
  }
}
