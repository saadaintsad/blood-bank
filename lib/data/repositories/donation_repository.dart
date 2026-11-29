import '../../models/donation.dart';

/// What the app needs for a donor's donation history.
///
/// MockDonationRepository implements it for now; a Supabase version comes
/// later.
abstract class DonationRepository {
  /// Every donation of [donorId], newest first. The last donation date
  /// from registration is included as the first (oldest) entry.
  Future<List<Donation>> getDonations(String donorId);

  /// Records a donation that [donorId] adds by hand and returns it.
  ///
  /// [date] is required and can't be in the future; [place] and [note]
  /// are optional. Throws [DonationException] when the rules aren't met.
  /// Updates the donor's last donation date and status too.
  Future<Donation> addDonation({
    required String donorId,
    required DateTime date,
    String? place,
    String? note,
  });
}

/// Thrown when saving a donation fails. [message] is safe to show.
class DonationException implements Exception {
  const DonationException(this.message);

  final String message;

  @override
  String toString() => 'DonationException: $message';
}
