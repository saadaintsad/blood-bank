import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../../providers/edit_profile_provider.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../utils/validators.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/location_fields.dart';
import '../../../widgets/section_header.dart';

/// The Edit profile form: name, and for donors the location fields.
///
/// Stateful only for the Form's key, which runs the text fields'
/// validators at once. The values live in EditProfileProvider.
class EditProfileForm extends StatefulWidget {
  const EditProfileForm({super.key});

  @override
  State<EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<EditProfileForm> {
  final _formKey = GlobalKey<FormState>();

  Future<void> _save() async {
    FocusScope.of(context).unfocus(); // Close the keyboard.
    final edit = context.read<EditProfileProvider>();
    final auth = context.read<AuthProvider>();
    // Read these before the `await`: after it, this widget may be gone.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final success = await edit.save(
      auth,
      textFieldsValid: _formKey.currentState!.validate(),
    );
    if (success) {
      messenger.showSnackBar(const SnackBar(content: Text('Profile updated.')));
      navigator.pop();
    } else if (auth.errorMessage != null) {
      messenger.showSnackBar(SnackBar(content: Text(auth.errorMessage!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final edit = context.watch<EditProfileProvider>();
    final isSaving = context.watch<AuthProvider>().isLoading;
    final showErrors = edit.showErrors;
    final textTheme = Theme.of(context).textTheme;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Full name',
            hint: 'Your full name',
            icon: Icons.person_outline,
            initialValue: edit.name,
            onChanged: edit.setName,
            autofillHints: const [AutofillHints.name],
            validator: (value) =>
                Validators.requiredField(value, fieldName: 'Name'),
          ),
          if (edit.isDonor) ...[
            const SectionHeader(title: 'Where you live'),
            Text(
              'Seekers search for donors by district and area. Your area is '
              'shown, never your exact address.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            LocationFields(
              district: edit.district,
              area: edit.area,
              extraLocationDetails: edit.extraLocationDetails,
              districtError: showErrors ? edit.districtError : null,
              areaError: showErrors ? edit.areaError : null,
              onDistrictChanged: edit.setDistrict,
              onAreaChanged: edit.setArea,
              onExtraChanged: (value) => edit.extraLocationDetails = value,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text(
            edit.isDonor
                ? 'Your mobile number, blood group, gender and date of '
                      "birth can't be changed. Your profile says why."
                : "Your mobile number can't be changed: it is your login.",
            style: textTheme.bodySmall?.copyWith(color: AppColors.inkMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Save changes',
            isLoading: isSaving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
