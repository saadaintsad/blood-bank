import 'package:bloodbank/data/supabase/auth_error_messages.dart';
import 'package:flutter_test/flutter_test.dart';
// The `as supabase` prefix keeps Supabase's AuthException apart from ours.
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

void main() {
  supabase.AuthApiException apiError(String code) =>
      supabase.AuthApiException('server text', statusCode: '400', code: code);

  test('wrong number or password gives one shared message', () {
    expect(
      authErrorMessage(apiError('invalid_credentials')),
      wrongCredentialsMessage,
    );
  });

  test('an existing account says to log in instead', () {
    expect(
      authErrorMessage(apiError('user_already_exists')),
      accountExistsMessage,
    );
    expect(authErrorMessage(apiError('email_exists')), accountExistsMessage);
  });

  test('password problems get their own messages', () {
    expect(authErrorMessage(apiError('weak_password')), weakPasswordMessage);
    expect(authErrorMessage(apiError('same_password')), samePasswordMessage);
    expect(
      authErrorMessage(apiError('current_password_mismatch')),
      wrongCurrentPasswordMessage,
    );
  });

  test('rate limiting asks the user to wait', () {
    expect(
      authErrorMessage(apiError('over_request_rate_limit')),
      tooManyAttemptsMessage,
    );
  });

  test('no connection says so', () {
    expect(
      authErrorMessage(supabase.AuthRetryableFetchException()),
      noConnectionMessage,
    );
  });

  test('unknown codes, database and other errors get the generic message', () {
    expect(authErrorMessage(apiError('something_new')), genericErrorMessage);
    expect(
      authErrorMessage(const supabase.PostgrestException(message: 'boom')),
      genericErrorMessage,
    );
    expect(authErrorMessage(StateError('bug')), genericErrorMessage);
  });
}
