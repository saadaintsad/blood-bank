import 'package:flutter/foundation.dart';

import '../data/repositories/donation_repository.dart';
import '../models/donation.dart';
import '../utils/donation_history.dart';
import '../utils/eligibility.dart';

/// The state of the Add donation form: date (required, not in the
/// future), hospital or place and a note (both optional).
class AddDonationProvider extends ChangeNotifier {
  AddDonationProvider(
    this._repository, {
    required this.donorId,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final DonationRepository _repository;
  final String donorId;
  final DateTime Function() _clock;

  /// Today, without the time. The date picker stops here.
  DateTime get today => dateOnly(_clock());

  DateTime? _date;
  DateTime? get date => _date;

  void setDate(DateTime value) {
    _date = value;
    notifyListeners();
  }

  // Text fields: the widgets keep the text; these hold the latest value.
  // No notifyListeners, because nothing else on screen depends on them.
  String place = '';
  String note = '';

  bool _showErrors = false;

  /// False until Save is pressed once, so an empty form isn't red at
  /// first.
  bool get showErrors => _showErrors;

  String? get dateError => donationDateError(_date, today);

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  String? _errorMessage;

  /// Set when the repository refused or failed to save.
  String? get errorMessage => _errorMessage;

  /// Saves the donation. Returns it, or null if the date is missing or
  /// the save failed (see [errorMessage]).
  Future<Donation?> submit() async {
    _showErrors = true;
    _errorMessage = null;
    if (dateError != null) {
      notifyListeners(); // Show the date error.
      return null;
    }

    _isSaving = true;
    notifyListeners();
    try {
      return await _repository.addDonation(
        donorId: donorId,
        date: _date!,
        place: place,
        note: note,
      );
    } on DonationException catch (error) {
      _errorMessage = error.message;
      return null;
    } catch (_) {
      _errorMessage = 'Could not save the donation. Please try again.';
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
