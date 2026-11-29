import 'package:flutter/foundation.dart';

import '../data/repositories/donation_repository.dart';
import '../models/donation.dart';
import '../utils/donation_history.dart' as history;

/// The state of the Donation history screen: the donor's donations,
/// newest first, and their total.
class DonationHistoryProvider extends ChangeNotifier {
  DonationHistoryProvider(this._repository, {required this.donorId});

  final DonationRepository _repository;

  /// The logged-in donor.
  final String donorId;

  List<Donation> _donations = const [];
  bool _isLoading = false;
  String? _errorMessage;

  /// Newest first.
  List<Donation> get donations => _donations;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalDonations => history.totalDonations(_donations);
  DateTime? get lastDonationDate => history.latestDonationDate(_donations);

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _donations = await _repository.getDonations(donorId);
    } catch (_) {
      _donations = const [];
      _errorMessage = 'Could not load your donations. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
