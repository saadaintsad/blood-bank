import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import 'auth_error_messages.dart' show genericErrorMessage, noConnectionMessage;

/// Postgres error codes we react to. Every database error carries one.
abstract final class PostgresCodes {
  /// Raised by our own rules (`raise exception ... using errcode =
  /// 'P0001'` in the migrations), with a message written for users.
  static const String ownRule = 'P0001';

  /// A row with the same key already exists.
  static const String duplicate = '23505';

  /// A link to another table points nowhere, e.g. a donation for someone
  /// without a donor profile.
  static const String missingLink = '23503';

  /// A `check (...)` on a column failed, e.g. a text that is too long.
  static const String checkFailed = '23514';
}

const String invalidDetailsMessage =
    'Some details are too long or not valid. Check them and try again.';

/// Turns an error from a database call into a short message that is safe
/// to show the user. Repositories handle their own special codes (like
/// [PostgresCodes.duplicate]) first and pass the rest here.
String databaseErrorMessage(Object error) {
  if (error is supabase.PostgrestException) {
    return switch (error.code) {
      // Our own rules already speak to the user, e.g. "Donors must be
      // 18 to 60 years old.", so show them as they are.
      PostgresCodes.ownRule => error.message,
      PostgresCodes.checkFailed => invalidDetailsMessage,
      _ => genericErrorMessage,
    };
  }
  // Without internet the client throws a plain http ClientException (see
  // auth_error_messages.dart for why we check the name).
  if (error.runtimeType.toString() == 'ClientException') {
    return noConnectionMessage;
  }
  return genericErrorMessage;
}
