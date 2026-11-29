import 'package:flutter/material.dart';

import '../../../widgets/confirm_dialog.dart';

// Mark Fulfilled and Cancel for a seeker's own request. My Requests and
// Request details both use these, so the dialog, its wording and the
// snackbar afterwards are the same on both screens.
//
// [close] does the actual work (a provider method) and returns an error
// message, or null on success.

/// Asks "Mark as fulfilled?" and, if confirmed, closes the request.
Future<void> confirmMarkFulfilled(
  BuildContext context, {
  required String patientName,
  required Future<String?> Function() close,
}) {
  return _confirmAndClose(
    context,
    title: 'Mark as fulfilled?',
    message:
        'Glad you found blood for $patientName. The request will close and '
        "can't be reopened.",
    confirmLabel: 'Mark Fulfilled',
    successMessage: 'Request marked Fulfilled.',
    close: close,
  );
}

/// Asks "Cancel this request?" and, if confirmed, closes the request.
Future<void> confirmCancelRequest(
  BuildContext context, {
  required Future<String?> Function() close,
}) {
  return _confirmAndClose(
    context,
    title: 'Cancel this request?',
    message:
        "It will close and can't be reopened. Without an open request, "
        "donors' phone numbers are hidden again.",
    confirmLabel: 'Cancel request',
    successMessage: 'Request cancelled.',
    close: close,
  );
}

Future<void> _confirmAndClose(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String successMessage,
  required Future<String?> Function() close,
}) async {
  // Read the messenger before any `await`: the screen may be gone after.
  final messenger = ScaffoldMessenger.of(context);

  final confirmed = await showConfirmDialog(
    context,
    title: title,
    message: message,
    confirmLabel: confirmLabel,
  );
  if (!confirmed) return;

  final error = await close();
  // The "closed by the seeker" notification is mocked for now (no
  // Firebase yet), so the snackbar says it was sent.
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        error ??
            "$successMessage Donors who tapped I'm Interested are told "
                "it's closed.",
      ),
    ),
  );
}
