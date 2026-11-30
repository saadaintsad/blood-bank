// Supabase has its own class called AuthException, and so do we. The
// `as supabase` prefix keeps them apart: `supabase.AuthException` is
// theirs, plain `AuthException` would be ours.
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

// Messages shared with the mock repository's wording, so both backends
// say the same thing.
const String wrongCredentialsMessage = 'Wrong mobile number or password.';
const String accountExistsMessage =
    'An account with this number already exists. Log in instead.';
const String wrongCurrentPasswordMessage = 'Current password is wrong.';
const String weakPasswordMessage = 'Use at least 8 characters';
const String samePasswordMessage =
    'Choose a password different from your current one.';
const String tooManyAttemptsMessage =
    'Too many attempts. Wait a minute and try again.';
const String noConnectionMessage =
    "Couldn't reach the server. Check your internet connection and try again.";
const String genericErrorMessage = 'Something went wrong. Please try again.';

/// Turns an error thrown by the Supabase client into a short message that
/// is safe to show the user.
///
/// Supabase errors carry a `code` such as "invalid_credentials". We match
/// on the code, never on the English `message`, because the message text
/// can change between server versions.
String authErrorMessage(Object error) {
  // AuthRetryableFetchException means the request never got an answer:
  // no internet, or the server could not be reached.
  if (error is supabase.AuthRetryableFetchException) {
    return noConnectionMessage;
  }
  if (error is supabase.AuthException) {
    return _messageForCode(error.code);
  }
  // Database (profiles table) errors.
  if (error is supabase.PostgrestException) {
    return genericErrorMessage;
  }
  // Without internet the database client throws a plain http
  // ClientException. Its type is in a package we don't depend on, so
  // recognise it by name.
  if (error.runtimeType.toString() == 'ClientException') {
    return noConnectionMessage;
  }
  return genericErrorMessage;
}

String _messageForCode(String? code) {
  switch (code) {
    case 'invalid_credentials':
      // Same text for a wrong number or a wrong password, so the app
      // does not reveal which numbers have accounts.
      return wrongCredentialsMessage;
    case 'user_already_exists':
    case 'email_exists':
      return accountExistsMessage;
    case 'weak_password':
      return weakPasswordMessage;
    case 'same_password':
      return samePasswordMessage;
    case 'over_request_rate_limit':
      return tooManyAttemptsMessage;
  }
  // "Require current password" is on in our project. Codes about the
  // current password (e.g. a mismatch) all mean the user typed it wrong.
  if (code != null && code.contains('current_password')) {
    return wrongCurrentPasswordMessage;
  }
  return genericErrorMessage;
}
