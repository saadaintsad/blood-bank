import '../models/donor.dart';
import '../models/user.dart';
import 'auth_provider.dart';
import 'safe_change_notifier.dart';

/// The form state of Edit profile.
///
/// Everyone can change their name. Donors can also change their district,
/// area and extra location details. Phone, blood group, gender and date
/// of birth are locked (the Profile screen explains why), so they are not
/// here at all.
class EditProfileProvider extends SafeChangeNotifier {
  /// Starts with the user's current details filled in.
  EditProfileProvider({required AppUser user, DonorProfile? profile})
    : isDonor = profile != null,
      _name = user.name,
      _district = profile?.district,
      _area = profile?.area ?? '',
      extraLocationDetails = profile?.extraLocationDetails ?? '';

  /// Donors see the location fields; other users only the name.
  final bool isDonor;

  String _name;
  String? _district;
  String _area;

  /// Typed straight into a text field and optional, so a plain field is
  /// enough (nothing on screen depends on it while typing).
  String extraLocationDetails;

  bool _showErrors = false;

  String get name => _name;
  String? get district => _district;
  String get area => _area;

  /// False until Save is pressed once, so a fresh form shows no errors.
  bool get showErrors => _showErrors;

  void setName(String value) {
    _name = value;
    notifyListeners();
  }

  /// Changing the district clears the area, because areas belong to one
  /// district (the same rule as donor registration).
  void setDistrict(String value) {
    if (value == _district) return;
    _district = value;
    _area = '';
    notifyListeners();
  }

  void setArea(String value) {
    _area = value;
    notifyListeners();
  }

  String? get nameError => _name.trim().isEmpty ? 'Enter your name' : null;

  String? get districtError =>
      isDonor && _district == null ? 'Choose your district' : null;

  String? get areaError =>
      isDonor && _area.trim().isEmpty ? 'Enter your area' : null;

  bool get isValid =>
      nameError == null && districtError == null && areaError == null;

  /// Checks the form and saves it through [auth]. Returns true on success;
  /// on failure the errors show on screen, or auth.errorMessage says why.
  ///
  /// [textFieldsValid] is the result of the Form's validate(), which
  /// checks the typed fields (name, a typed area).
  Future<bool> save(AuthProvider auth, {required bool textFieldsValid}) async {
    if (!textFieldsValid || !isValid) {
      _showErrors = true;
      notifyListeners();
      return false;
    }
    return auth.updateProfile(
      name: _name.trim(),
      district: isDonor ? _district : null,
      area: isDonor ? _area.trim() : null,
      extraLocationDetails: isDonor ? extraLocationDetails : null,
    );
  }
}
