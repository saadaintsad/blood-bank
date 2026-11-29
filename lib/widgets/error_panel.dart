import 'package:flutter/material.dart';

import 'app_button.dart';
import 'message_panel.dart';

/// The app's error state: a "cloud off" icon, what went wrong, and a
/// Try again button.
///
/// Example:
///   ErrorPanel(message: provider.errorMessage!, onRetry: provider.load)
///
/// [message] says what failed ("Couldn't load your requests."); the
/// button is the "try again" part, so the message doesn't repeat it.
class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MessagePanel(
      icon: Icons.cloud_off_outlined,
      title: message,
      action: AppButton(
        label: 'Try again',
        icon: Icons.refresh,
        variant: AppButtonVariant.outlined,
        onPressed: onRetry,
      ),
    );
  }
}
