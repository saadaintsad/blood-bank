import '../data/repositories/donor_repository.dart';
import '../models/donor.dart';
import '../models/enums.dart';
import 'safe_change_notifier.dart';

/// The state of the Settings screen's two donor switches: "Receive blood
/// request alerts" and "Available to donate".
///
/// The two are independent ("Notifications" in docs/requirements.md):
/// turning alerts off never changes availability, and the other way round.
/// app.dart creates a new one each time Settings opens.
class SettingsProvider extends SafeChangeNotifier {
  SettingsProvider(this._donorRepository, {required this.userId});

  final DonorRepository _donorRepository;

  /// The logged-in user.
  final String userId;

  DonorProfile? _profile;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isSavingAlerts = false;
  bool _isSavingAvailability = false;

  bool get isLoading => _isLoading;

  /// Set when loading failed.
  String? get errorMessage => _errorMessage;

  /// True when the user has a donor profile, so the donor switches apply.
  bool get isDonor => _profile != null;

  bool get receiveAlerts => _profile?.receiveAlerts ?? false;

  /// True when the donor hasn't switched themselves to Not available.
  bool get isSwitchedOn => _profile?.status != DonorStatus.notAvailable;

  bool get isSavingAlerts => _isSavingAlerts;
  bool get isSavingAvailability => _isSavingAvailability;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _profile = await _donorRepository.getProfile(userId);
    } catch (_) {
      _errorMessage = 'Could not load your settings. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Turns request alerts on or off. Returns null on success, or a
  /// message for a snackbar.
  Future<String?> setReceiveAlerts(bool value) async {
    _isSavingAlerts = true;
    notifyListeners();
    try {
      _profile = await _donorRepository.setReceiveAlerts(
        userId,
        receiveAlerts: value,
      );
      return null;
    } on DonorException catch (error) {
      return error.message;
    } catch (_) {
      return 'Could not change your alerts. Please try again.';
    } finally {
      _isSavingAlerts = false;
      notifyListeners();
    }
  }

  /// Switches between available and Not available (Red), like the switch
  /// on the Dashboard. Returns null on success, or a message.
  Future<String?> setAvailable(bool available) async {
    _isSavingAvailability = true;
    notifyListeners();
    try {
      _profile = await _donorRepository.setAvailable(
        userId,
        available: available,
      );
      return null;
    } on DonorException catch (error) {
      return error.message;
    } catch (_) {
      return 'Could not change your status. Please try again.';
    } finally {
      _isSavingAvailability = false;
      notifyListeners();
    }
  }
}
