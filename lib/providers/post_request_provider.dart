import '../data/repositories/hospital_repository.dart';
import '../data/repositories/request_repository.dart';
import '../models/blood_request.dart';
import '../models/hospital.dart';
import '../models/new_blood_request.dart';
import '../models/user.dart';
import '../utils/eligibility.dart' show dateOnly;
import '../utils/phone_number.dart';
import '../utils/request_rules.dart';
import 'safe_change_notifier.dart';

/// The state of the Post Request form.
///
/// app.dart creates one each time the screen opens and calls [load], which
/// checks the 3-open-requests limit before the user types anything.
///
/// The hospital is picked from [HospitalRepository]'s list for the chosen
/// district, or typed in ("Other", or when the district has no list).
class PostRequestProvider extends SafeChangeNotifier {
  PostRequestProvider(
    this._repository, {
    required this.owner,
    required this.hospitals,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       // The user's own number is the usual contact, so start with it.
       contactPhone = owner.phone;

  final RequestRepository _repository;

  /// Where the hospital list for each district comes from.
  final HospitalRepository hospitals;

  /// The logged-in user posting the request.
  final AppUser owner;

  final DateTime Function() _clock;

  DateTime get today => dateOnly(_clock());

  // ---- Answers --------------------------------------------------------
  // Text fields: plain fields, because the text box already shows what
  // was typed (same pattern as DonorRegistrationProvider).

  String patientName = '';

  /// The typed hospital name. Used only when [needsTypedHospital].
  String hospital = '';
  String contactPhone;
  String notes = '';

  // Pickers: private with setters that redraw the screen.

  String? _bloodGroup;
  int _units = minUnits;
  String? _district;
  DateTime? _requiredDate;

  String? get bloodGroup => _bloodGroup;
  int get units => _units;
  String? get district => _district;
  DateTime? get requiredDate => _requiredDate;

  void setBloodGroup(String group) {
    _bloodGroup = group;
    notifyListeners();
  }

  /// Changes the units by [change] (+1 or -1), kept between [minUnits]
  /// and [maxUnits].
  void changeUnits(int change) {
    _units = (_units + change).clamp(minUnits, maxUnits);
    notifyListeners();
  }

  /// Picks the district and loads its hospital list. A hospital picked
  /// for another district no longer fits, so the choice is cleared.
  ///
  /// The returned Future finishes when the list has loaded; tests wait
  /// for it, the screen doesn't need to.
  Future<void> setDistrict(String district) async {
    if (district == _district) return; // Nothing changed.
    _district = district;
    _selectedHospital = null;
    _isOtherHospital = false;
    notifyListeners();
    await _loadHospitals(district);
  }

  void setRequiredDate(DateTime date) {
    _requiredDate = date;
    notifyListeners();
  }

  // ---- Hospital --------------------------------------------------------

  /// Lists already loaded, by district, so switching back is instant.
  final Map<String, List<Hospital>> _hospitalsByDistrict = {};

  bool _isLoadingHospitals = false;
  bool _hospitalsFailed = false;
  Hospital? _selectedHospital;
  bool _isOtherHospital = false;

  /// True while the chosen district's hospitals are loading.
  bool get isLoadingHospitals => _isLoadingHospitals;

  /// True when the list couldn't be loaded. The name is then typed in.
  bool get hospitalsFailed => _hospitalsFailed;

  /// The chosen district's hospitals (empty before a district is chosen).
  List<Hospital> get hospitalChoices =>
      _hospitalsByDistrict[_district] ?? const [];

  /// The hospital picked from the list, or null.
  Hospital? get selectedHospital => _selectedHospital;

  /// True after "Other (type the name)" was picked.
  bool get isOtherHospital => _isOtherHospital;

  /// True when the picker list is shown: a district is chosen and it has
  /// hospitals on our list.
  bool get showsHospitalList =>
      _district != null &&
      !_isLoadingHospitals &&
      !_hospitalsFailed &&
      hospitalChoices.isNotEmpty;

  /// True when the name box is shown: "Other" was picked, or the district
  /// has no list (or it failed to load).
  bool get needsTypedHospital =>
      _district != null &&
      !_isLoadingHospitals &&
      (_isOtherHospital || !showsHospitalList);

  void selectHospital(Hospital hospital) {
    _selectedHospital = hospital;
    _isOtherHospital = false;
    notifyListeners();
  }

  void chooseOtherHospital() {
    _selectedHospital = null;
    _isOtherHospital = true;
    notifyListeners();
  }

  Future<void> _loadHospitals(String district) async {
    if (_hospitalsByDistrict.containsKey(district)) {
      // Loaded before. (Also ends a "loading" left by a district the
      // user moved away from before its list arrived.)
      _isLoadingHospitals = false;
      _hospitalsFailed = false;
      notifyListeners();
      return;
    }
    _isLoadingHospitals = true;
    _hospitalsFailed = false;
    notifyListeners();

    var failed = false;
    try {
      _hospitalsByDistrict[district] = await hospitals.getHospitals(district);
    } catch (_) {
      // Not fatal: the user types the name, as before the list existed.
      failed = true;
    }
    // The user may have picked another district while this one loaded;
    // that district's own load sets the state then.
    if (district != _district) return;
    _isLoadingHospitals = false;
    _hospitalsFailed = failed;
    notifyListeners();
  }

  // ---- Errors for the pickers ----------------------------------------
  // Text fields check themselves with `validator:`; pickers can't, so
  // their messages come from here, shown after the first submit.

  bool _showErrors = false;
  bool get showErrors => _showErrors;

  String? get bloodGroupError =>
      _bloodGroup == null ? "Choose the patient's blood group" : null;

  String? get districtError =>
      _district == null ? "Choose the hospital's district" : null;

  /// Error for the hospital picker. The typed name checks itself (it is a
  /// text field), so this only covers the list.
  String? get hospitalError {
    if (_district == null) return null; // districtError says it already.
    if (_isLoadingHospitals) return 'Wait for the hospital list to load';
    if (showsHospitalList && !_isOtherHospital && _selectedHospital == null) {
      return 'Choose the hospital, or Other to type its name';
    }
    return null;
  }

  String? get requiredDateErrorText => requiredDateError(_requiredDate, today);

  bool get _pickersValid =>
      bloodGroupError == null &&
      districtError == null &&
      hospitalError == null &&
      requiredDateErrorText == null;

  // ---- Loading and submitting ------------------------------------------

  bool _isChecking = false;
  bool _limitReached = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  /// True while [load] checks how many requests are open.
  bool get isChecking => _isChecking;

  /// True when the user already has [maxOpenRequests] open requests. The
  /// screen then explains the limit instead of showing the form.
  bool get limitReached => _limitReached;

  bool get isSubmitting => _isSubmitting;

  /// Message from the last failed submit, or null.
  String? get errorMessage => _errorMessage;

  /// Call once when the screen opens.
  Future<void> load() async {
    _isChecking = true;
    notifyListeners();
    try {
      final open = await _repository.getOpenRequests(owner.id);
      _limitReached = open.length >= maxOpenRequests;
    } catch (_) {
      // Not fatal: show the form. The repository checks the limit again
      // when the request is posted.
      _limitReached = false;
    } finally {
      _isChecking = false;
      notifyListeners();
    }
  }

  /// Posts the request. Returns it on success, or null if something is
  /// missing or the repository refused it (see [errorMessage]).
  ///
  /// [textFieldsValid] is the result of the Form's validate(), which
  /// checks the name, phone and (when shown) typed hospital boxes.
  Future<BloodRequest?> submit({required bool textFieldsValid}) async {
    _showErrors = true;
    _errorMessage = null;
    if (!textFieldsValid || !_pickersValid) {
      notifyListeners(); // Show the picker errors.
      return null;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final trimmedNotes = notes.trim();
      final picked = _selectedHospital;
      return await _repository.createRequest(
        NewBloodRequest(
          ownerId: owner.id,
          patientName: patientName.trim(),
          bloodGroup: _bloodGroup!,
          unitsNeeded: _units,
          // A listed hospital's name and id, or the typed name.
          hospital: picked?.name ?? hospital.trim(),
          hospitalId: picked?.id,
          district: _district!,
          requiredDate: _requiredDate!,
          // Always save 01XXXXXXXXX, even if +880… was typed. The form's
          // phone validator has already made sure this isn't null.
          contactPhone: normalizeBangladeshiPhone(contactPhone)!,
          notes: trimmedNotes.isEmpty ? null : trimmedNotes,
        ),
      );
    } on RequestException catch (error) {
      _errorMessage = error.message;
      // Another tab or device may have posted in the meantime.
      if (error.message == openRequestLimitMessage) _limitReached = true;
      return null;
    } catch (_) {
      _errorMessage = 'Could not post the request. Please try again.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
