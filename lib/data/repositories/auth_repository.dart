import '../../models/user.dart';

/// What the app needs from an authentication service.
///
/// This is an *abstract* class: it only lists the methods, without code.
/// MockAuthRepository fills them in with an in-memory store, and
/// SupabaseAuthRepository fills them in for real. main.dart picks one;
/// no screen has to change, because screens only know about this interface.
abstract class AuthRepository {
  /// Logs in with a mobile number (already normalized to 01XXXXXXXXX) and
  /// a password. Returns the user, or throws [AuthException] on failure.
  Future<AppUser> logIn({required String phone, required String password});

  /// Creates a new account and returns it. [phone] must already be
  /// normalized. Throws [AuthException] if the number is already in use.
  Future<AppUser> signUp({
    required String name,
    required String phone,
    required String password,
  });

  /// Changes the name of account [userId] and returns the updated user.
  /// Throws [AuthException] if the account doesn't exist.
  Future<AppUser> updateName(String userId, {required String name});

  /// Changes the password of the account with this [phone]. Throws
  /// [AuthException] when [currentPassword] is wrong.
  Future<void> changePassword({
    required String phone,
    required String currentPassword,
    required String newPassword,
  });

  /// The user from a login saved on this device (e.g. after the app was
  /// closed or the page reloaded), or null when nobody is logged in.
  Future<AppUser?> restoreSession();

  /// Ends the login on the server and forgets the saved session.
  Future<void> logOut();
}

/// Thrown when an account action (log in, sign up, edits) fails. [message] is safe to show
/// to the user.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => 'AuthException: $message';
}
