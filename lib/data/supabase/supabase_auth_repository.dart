import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../models/user.dart';
import '../repositories/auth_repository.dart';
import 'auth_email.dart';
import 'auth_error_messages.dart';

/// Accounts stored in Supabase: Supabase Auth checks passwords, and the
/// `profiles` table holds each user's name and phone.
///
/// The `profiles` row is made by a database trigger when someone signs up
/// (supabase/migrations/20261130000000_profiles.sql). Row Level Security
/// lets each user read and edit only their own row.
///
/// [AppUser.isDonor] is always false here. Donor profiles are still mock
/// data, so AuthProvider asks the DonorRepository instead.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  /// The client that Supabase.initialize() set up in main.dart.
  final supabase.SupabaseClient _client;

  supabase.GoTrueClient get _auth => _client.auth;

  @override
  Future<AppUser> logIn({required String phone, required String password}) {
    return _guard(() async {
      final response = await _auth.signInWithPassword(
        email: authEmailForPhone(phone),
        password: password,
      );
      return _loadUser(response.user!);
    });
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String phone,
    required String password,
  }) {
    return _guard(() async {
      final response = await _auth.signUp(
        email: authEmailForPhone(phone),
        password: password,
        // Saved as the user's metadata. The trigger copies the name into
        // `profiles`; it takes the phone from the email, not from here.
        data: {'name': name.trim(), 'phone': phone},
      );
      final user = response.user;
      if (user == null || response.session == null) {
        // Only happens if email confirmation was switched back on.
        throw const AuthException(genericErrorMessage);
      }
      return AppUser(id: user.id, name: name.trim(), phone: phone);
    });
  }

  @override
  Future<AppUser> updateName(String userId, {required String name}) {
    return _guard(() async {
      // `.select().single()` returns the row as it is after the update.
      // RLS only lets this succeed for the user's own row.
      final row = await _client
          .from('profiles')
          .update({'name': name.trim()})
          .eq('id', userId)
          .select('id, name, phone')
          .single();
      return _userFromRow(row);
    });
  }

  @override
  Future<void> changePassword({
    required String phone,
    required String currentPassword,
    required String newPassword,
  }) {
    return _guard(() async {
      // 1. Check the current password by logging in with it. This also
      //    gives a fresh session, which Supabase asks for before a
      //    password change.
      try {
        await _auth.signInWithPassword(
          email: authEmailForPhone(phone),
          password: currentPassword,
        );
      } on supabase.AuthApiException catch (error) {
        if (error.code == 'invalid_credentials') {
          throw const AuthException(wrongCurrentPasswordMessage);
        }
        rethrow;
      }
      // 2. Change it. Our project has "require current password" on, so
      //    the server checks currentPassword again itself.
      await _auth.updateUser(
        supabase.UserAttributes(
          password: newPassword,
          currentPassword: currentPassword,
        ),
      );
    });
  }

  @override
  Future<AppUser?> restoreSession() async {
    // supabase_flutter saves the session on the device (localStorage in
    // Chrome) and loads it during Supabase.initialize(), so it is ready
    // here without a network call.
    final user = _auth.currentSession?.user;
    if (user == null) return null;
    try {
      return await _loadUser(user);
    } catch (_) {
      // Offline, or the profile can't be read: still let the user in,
      // using the name and phone saved with the account at sign-up.
      return _userFromMetadata(user);
    }
  }

  @override
  Future<void> logOut() {
    return _guard(() => _auth.signOut());
  }

  /// Reads the user's own `profiles` row. The row is the source of truth
  /// for the name, because Edit profile changes it there.
  Future<AppUser> _loadUser(supabase.User user) async {
    final row = await _client
        .from('profiles')
        .select('id, name, phone')
        .eq('id', user.id)
        .maybeSingle(); // null instead of an error when there is no row
    if (row == null) return _userFromMetadata(user);
    return _userFromRow(row);
  }

  AppUser _userFromRow(Map<String, dynamic> row) {
    return AppUser(
      id: row['id'] as String,
      name: row['name'] as String,
      phone: row['phone'] as String,
    );
  }

  AppUser _userFromMetadata(supabase.User user) {
    final metadata = user.userMetadata ?? const {};
    return AppUser(
      id: user.id,
      name: (metadata['name'] as String?) ?? '',
      phone: phoneFromAuthEmail(user.email) ?? '',
    );
  }

  /// Runs [action] and turns any Supabase or network error into our own
  /// [AuthException] with a friendly message, which AuthProvider shows.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthException {
      rethrow; // Already friendly.
    } catch (error) {
      throw AuthException(authErrorMessage(error));
    }
  }
}
