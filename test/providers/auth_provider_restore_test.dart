import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/data/repositories/auth_repository.dart';
import 'package:bloodbank/models/donor.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:bloodbank/models/user.dart';
import 'package:bloodbank/providers/auth_provider.dart';
import 'package:flutter_test/flutter_test.dart';

/// Session restore and log out: the parts of AuthProvider that a
/// Supabase login adds. Logging in, signing up and edits are tested in
/// auth_provider_test.dart.
void main() {
  // An AuthProvider whose account service "has" a saved login for [user].
  AuthProvider providerWith(
    AppUser? user, {
    MockDonorRepository? donors,
    bool throwOnRestore = false,
    bool throwOnLogOut = false,
  }) {
    return AuthProvider(
      _RestoringAuthRepository(
        user,
        throwOnRestore: throwOnRestore,
        throwOnLogOut: throwOnLogOut,
      ),
      donors ?? MockDonorRepository(MockStore(), delay: Duration.zero),
    );
  }

  DonorProfile profileFor(String userId) => DonorProfile(
    userId: userId,
    bloodGroup: 'A-',
    gender: Gender.male,
    dateOfBirth: DateTime(1995, 6, 1),
    district: 'Dhaka',
    area: 'Rampura',
    status: DonorStatus.available,
  );

  test('a saved login logs the user back in', () async {
    final auth = providerWith(
      const AppUser(id: 'real-1', name: 'Real User', phone: '01811111111'),
    );

    final restoring = auth.restoreSession();
    // True straight away, before the first await finishes.
    expect(auth.isRestoring, isTrue);
    await restoring;

    expect(auth.isRestoring, isFalse);
    expect(auth.currentUser!.name, 'Real User');
    expect(auth.currentUser!.isDonor, isFalse);
  });

  test('the donor flag comes from the donor repository', () async {
    final donors = MockDonorRepository(MockStore(), delay: Duration.zero);
    // A donor profile saved earlier for this (e.g. Supabase) account.
    await donors.registerDonor(profileFor('real-2'));
    final auth = providerWith(
      const AppUser(id: 'real-2', name: 'Real Donor', phone: '01822222222'),
      donors: donors,
    );

    await auth.restoreSession();

    expect(auth.currentUser!.isDonor, isTrue);
    expect(auth.donorProfile, isNotNull);
  });

  test('no saved login leaves the user logged out', () async {
    final auth = providerWith(null);
    await auth.restoreSession();
    expect(auth.isLoggedIn, isFalse);
    expect(auth.isRestoring, isFalse);
  });

  test('an error while restoring also leaves the user logged out', () async {
    final auth = providerWith(null, throwOnRestore: true);
    await auth.restoreSession();
    expect(auth.isLoggedIn, isFalse);
    expect(auth.isRestoring, isFalse);
  });

  test('logOut clears the user even if the server call fails', () async {
    final auth = providerWith(
      const AppUser(id: 'real-3', name: 'Real User', phone: '01833333333'),
      throwOnLogOut: true,
    );
    await auth.restoreSession();

    await auth.logOut();

    expect(auth.isLoggedIn, isFalse);
  });
}

/// A stand-in for SupabaseAuthRepository: it "has" a saved session for
/// [user] and can fail on purpose. Only the methods these tests use work.
class _RestoringAuthRepository implements AuthRepository {
  _RestoringAuthRepository(
    this.user, {
    this.throwOnRestore = false,
    this.throwOnLogOut = false,
  });

  final AppUser? user;
  final bool throwOnRestore;
  final bool throwOnLogOut;

  @override
  Future<AppUser?> restoreSession() async {
    if (throwOnRestore) throw const AuthException('offline');
    return user;
  }

  @override
  Future<void> logOut() async {
    if (throwOnLogOut) throw const AuthException('offline');
  }

  @override
  Future<AppUser> logIn({required String phone, required String password}) =>
      throw UnimplementedError();

  @override
  Future<AppUser> signUp({
    required String name,
    required String phone,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<AppUser> updateName(String userId, {required String name}) =>
      throw UnimplementedError();

  @override
  Future<void> changePassword({
    required String phone,
    required String currentPassword,
    required String newPassword,
  }) => throw UnimplementedError();
}
