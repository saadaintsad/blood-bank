import 'package:flutter/foundation.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/donor_repository.dart';
import '../data/repositories/push_notifications.dart';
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
    // A private field filled from a named parameter: callers still write
    // `push: ...` (Dart drops the underscore from the parameter's name).
    this._push,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  // The provider talks to the interfaces, not to the mocks directly, so the
  // Supabase versions can be swapped in later from app.dart.
  final AuthRepository _authRepository;
  final DonorRepository _donorRepository;

  /// Saves this device's push token after login and removes it on logout.
  /// Null (most tests) means no push notifications.
  final PushNotifications? _push;

  /// Gives the current time. Tests pass a fixed one.
  final DateTime Function() _clock;

  AppUser? _currentUser;
  DonorProfile? _donorProfile;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isRestoring = false;

  /// The logged-in user, or null when nobody is logged in.
  AppUser? get currentUser => _currentUser;

  /// True while a login, sign-up or donor registration is running.
  bool get isLoading => _isLoading;

  /// Message from the last failed action, or null.
  String? get errorMessage => _errorMessage;

  bool get isLoggedIn => _currentUser != null;

  /// True while [restoreSession] checks for a saved login. The root
  /// screen waits for it, so Home doesn't flash up before a logged-in
  /// user's tabs.
  bool get isRestoring => _isRestoring;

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

  /// Logs back in from a session saved on this device, if there is one.
  /// app.dart calls this once at start-up. Never throws: if anything
  /// fails, the user simply starts logged out.
  Future<void> restoreSession() async {
    // Set before the first `await`, so it is already true when the first
    // frame is drawn (app.dart calls this as the provider is created).
    _isRestoring = true;
    try {
      final user = await _authRepository.restoreSession();
      if (user != null) {
        await _setUser(user);
        _startPush();
      }
    } catch (_) {
      _currentUser = null;
      _donorProfile = null;
    } finally {
      _isRestoring = false;
      notifyListeners();
    }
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
      await _setUser(user);
      _startPush();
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
      _startPush();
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
  /// The local state is cleared first, so the screen switches straight
  /// away. Then the repository ends the session on the server (Supabase)
  /// and forgets the saved one. If that fails (e.g. offline) we ignore it:
  /// the user asked to leave, and the server session expires by itself.
  Future<void> logOut() async {
    _currentUser = null;
    _donorProfile = null;
    _errorMessage = null;
    notifyListeners(); // Screens watching us switch to the logged-out view.
    // Remove this phone's push token *before* the session ends: the
    // server only lets a logged-in user delete their own token.
    try {
      await _push?.stop();
    } catch (_) {
      // Offline, or no notifications here: logging out still goes on.
    }
    try {
      await _authRepository.logOut();
    } catch (_) {
      // See above: nothing useful to tell the user.
    }
  }

  /// Starts push notifications for the user who just logged in.
  ///
  /// Not awaited: asking for permission shows a dialog and saving the
  /// token needs the network, and neither should hold up logging in. Any
  /// error is ignored; the next login tries again.
  void _startPush() {
    final push = _push;
    if (push == null) return;
    push.start().catchError((Object _) {});
  }

  /// Makes [user] the logged-in user and loads their donor profile.
  ///
  /// Whether someone is a donor comes from the DonorRepository (the
  /// donor profile), not from the account. That keeps one source of
  /// truth, and mock and Supabase work the same way.
  Future<void> _setUser(AppUser user) async {
    final profile = await _donorRepository.getProfile(user.id);
    _currentUser = user.copyWith(isDonor: profile != null);
    _donorProfile = profile;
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
    } catch (_) {
      // Anything unexpected (a bug, a strange server reply): still show
      // a message instead of failing silently.
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      // `finally` runs after success *and* failure, so the spinner always
      // stops.
      _isLoading = false;
      notifyListeners();
    }
  }
}
