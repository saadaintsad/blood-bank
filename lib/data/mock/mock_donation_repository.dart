import '../../models/donation.dart';
import '../../models/enums.dart';
import '../../utils/donation_history.dart';
import '../repositories/donation_repository.dart';
import 'mock_store.dart';

/// Reads and adds donations in a [MockStore]. No network calls.
class MockDonationRepository implements DonationRepository {
  MockDonationRepository(
    this._store, {
    this.delay = const Duration(milliseconds: 400),
  });

  final MockStore _store;

  /// Pretend server delay. Tests pass Duration.zero.
  final Duration delay;

  @override
  Future<List<Donation>> getDonations(String donorId) async {
    await Future.delayed(delay);
    final donations = _store.donationsById.values.where(
      (donation) => donation.donorId == donorId,
    );
    return newestFirst(donations);
  }

  @override
  Future<Donation> addDonation({
    required String donorId,
    required DateTime date,
    String? place,
    String? note,
  }) async {
    await Future.delayed(delay);
    _checkRules(donorId, date);
    return _store.recordDonation(
      donorId: donorId,
      date: date,
      source: DonationSource.manual,
      place: _blankToNull(place),
      note: _blankToNull(note),
    );
  }

  @override
  Future<Donation> recordInterestDonation({
    required String donorId,
    required DateTime date,
    String? place,
    String? requestId,
  }) async {
    await Future.delayed(delay);
    _checkRules(donorId, date);
    return _store.recordDonation(
      donorId: donorId,
      date: date,
      source: DonationSource.interest,
      place: _blankToNull(place),
      requestId: requestId,
    );
  }

  /// The same checks the database makes. Throws [DonationException].
  void _checkRules(String donorId, DateTime date) {
    if (!_store.donorProfilesByUserId.containsKey(donorId)) {
      throw const DonationException('Only donors can add donations.');
    }
    final dateError = donationDateError(date, _store.now);
    if (dateError != null) throw DonationException(dateError);
  }

  /// Empty or spaces-only text is saved as "no value".
  String? _blankToNull(String? text) {
    final trimmed = text?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
