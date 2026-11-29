import 'package:flutter/foundation.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/donor_repository.dart';
import '../models/donor.dart';
import '../models/enums.dart';
import '../models/user.dart';
import '../utils/eligibility.dart';

/// Holds the login state and tells listening widgets when it changes.
///
/// A ChangeNotifier is a class that can call notifyListeners(). Widgets
/// that "watch" it (with Provider's context.watch) rebuild when it does.
class AuthProvider extends ChangeNotifier {
  AuthProvider(
    this._authRepository,
    this._donorRepository, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  // The provider talks to the interfaces, not to the mocks directly, so the
  // Supabase versions can be swapped in later from app.dart.
  final AuthRepository _authRepository;
  final DonorRepository _donorRepository;

  /// Gives the current time. Tests pass a fixed one.
  final DateTime Function() _clock;

  AppUser? _currentUser;
  DonorProfile? _donorProfile;
  bool _isLoading = false;
  String? _errorMessage;

  /// The logged-in user, or null when nobody is logged in.
  AppUser? get currentUser => _currentUser;

  /// True while a login, sign-up or donor registration is running.
  bool get isLoading => _isLoading;

  /// Message from the last failed action, or null.
  String? get errorMessage => _errorMessage;

  bool get isLoggedIn => _currentUser != null;

  /// The logged-in user's own donor profile, or null when they aren't a
  /// donor (or nobody is logged in). Home's donor card shows it.
  DonorProfile? get donorProfile => _donorProfile;

  /// The donor's status today (Yellow turns Green by itself), or null.
  DonorStatus? get donorStatus {
    final profile = _donorProfile;
    if (profile == null) return null;
    return currentStatus(
      profile.status,
      profile.lastDonationDate,
      profile.gender,
      _clock(),
    );
  }

  /// Days until a Yellow donor can give again, 0 otherwise.
  int get daysUntilAvailable {
    final profile = _donorProfile;
    if (profile == null) return 0;
    return daysUntilEligible(
      profile.lastDonationDate,
      profile.gender,
      _clock(),
    );
  }

  /// Tries to log in. Returns true on success.
  ///
  /// [phone] must already be normalized to 01XXXXXXXXX.
  Future<bool> logIn({required String phone, required String password}) {
    return _run(() async {
      final user = await _authRepository.logIn(
        phone: phone,
        password: password,
      );
      _currentUser = user;
      _donorProfile = user.isDonor
          ? await _donorRepository.getProfile(user.id)
          : null;
    });
  }

  /// Creates a seeker account and logs straight into it. Returns true on
  /// success. [phone] must already be normalized.
  Future<bool> signUp({
    required String name,
    required String phone,
    required String password,
  }) {
    return _run(() async {
      _currentUser = await _authRepository.signUp(
        name: name,
        phone: phone,
        password: password,
      );
      _donorProfile = null; // A new account is never a donor yet.
    });
  }

  /// Adds [profile] to the logged-in account, making the user a donor.
  /// Returns true on success.
  ///
  /// For a brand-new user, call [signUp] first so there is an account
  /// (and a user id) to attach the profile to.
  Future<bool> registerDonor(DonorProfile profile) {
    return _run(() async {
      _donorProfile = await _donorRepository.registerDonor(profile);
      _currentUser = _currentUser!.copyWith(isDonor: true);
    });
  }

  /// Loads the donor profile again, e.g. after the Dashboard changed the
  /// donor's availability or recorded a donation. Errors keep the old one.
  Future<void> refreshDonorProfile() async {
    final user = _currentUser;
    if (user == null || !user.isDonor) return;
    try {
      _donorProfile = await _donorRepository.getProfile(user.id);
    } catch (_) {
      return; // Keep showing what we had.
    }
    notifyListeners();
  }

  /// Saves Edit profile: the name for everyone, and for donors also the
  /// location ([district], [area], [extraLocationDetails]). Returns true
  /// on success. Pass a null [district] for users who aren't donors.
  ///
  /// Blood group, gender, date of birth and phone are locked, so they are
  /// not parameters here (see the Profile screen for why).
  Future<bool> updateProfile({
    required String name,
    String? district,
    String? area,
    String? extraLocationDetails,
  }) {
    return _run(() async {
      final user = _currentUser!;
      final updated = await _authRepository.updateName(user.id, name: name);
      // Keep isDonor from our copy: registering in this session already
      // set it, whatever the repository says.
      _currentUser = updated.copyWith(isDonor: user.isDonor);
      if (_donorProfile != null && district != null && area != null) {
        _donorProfile = await _donorRepository.updateLocation(
          user.id,
          district: district,
          area: area,
          extraLocationDetails: extraLocationDetails,
        );
      }
    });
  }

  /// Changes the logged-in user's password. Returns true on success;
  /// otherwise [errorMessage] says why (e.g. a wrong current password).
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _run(() async {
      await _authRepository.changePassword(
        phone: _currentUser!.phone,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
    });
  }

  /// Logs the current user out.
  ///
  /// With mock data there is nothing to tell a server, so we only clear
  /// the local state. The Supabase version will also sign out there.
  void logOut() {
    _currentUser = null;
    _donorProfile = null;
    _errorMessage = null;
    notifyListeners(); // Screens watching us switch to the logged-out view.
  }

  /// Runs [action] with the spinner on, and turns a repository error into
  /// [errorMessage]. Returns true if [action] finished without an error.
  ///
  /// logIn, signUp, registerDonor and the profile edits all need the same
  /// steps, so they share this helper instead of repeating them.
  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners(); // Show the spinner.

    try {
      await action();
      return true;
    } on AuthException catch (error) {
      _errorMessage = error.message;
      return false;
    } on DonorException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      // `finally` runs after success *and* failure, so the spinner always
      // stops.
      _isLoading = false;
      notifyListeners();
    }
  }
}
