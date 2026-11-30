import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../../theme/spacing.dart';
import '../../../utils/validators.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';

/// The Change password form: current password, new password, and the new
/// one again.
///
/// Stateful because it owns the text controllers and the Form's key. The
/// change itself is done by AuthProvider.
class ChangePasswordForm extends StatefulWidget {
  const ChangePasswordForm({super.key});

  @override
  State<ChangePasswordForm> createState() => _ChangePasswordFormState();
}

class _ChangePasswordFormState extends State<ChangePasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    // Read these before the `await`: after it, this widget may be gone.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final success = await auth.changePassword(
      currentPassword: _currentController.text,
      newPassword: _newController.text,
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Password changed. Use the new one next time you log in.'
              : auth.errorMessage!,
        ),
      ),
    );
    if (success) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;
    const gap = SizedBox(height: AppSpacing.md);

    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'Current password',
              icon: Icons.lock_outline,
              controller: _currentController,
              isPassword: true,
              autofillHints: const [AutofillHints.password],
              // Only check it was typed: older passwords may not meet
              // today's strength rules.
              validator: (value) => Validators.requiredField(
                value,
                fieldName: 'Current password',
              ),
            ),
            gap,
            AppTextField(
              label: 'New password',
              hint: 'At least 8 characters, letters and numbers',
              icon: Icons.lock_reset,
              controller: _newController,
              isPassword: true,
              autofillHints: const [AutofillHints.newPassword],
              validator: Validators.password,
            ),
            gap,
            AppTextField(
              label: 'Confirm new password',
              icon: Icons.lock_reset,
              controller: _confirmController,
              isPassword: true,
              textInputAction: TextInputAction.done,
              // No autofill hint here. In Chrome, Flutter turns each hint
              // into the id and name of a hidden <input> in one <form>. Two
              // "new-password" inputs with the same id confused the
              // browser, and after a failed attempt the New password field
              // stopped taking edits. Each hint is used once per form.
              validator: (value) =>
                  Validators.confirmPassword(value, _newController.text),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'Change password',
              isLoading: isLoading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
