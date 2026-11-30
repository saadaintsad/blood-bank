import '../../models/donation.dart';

/// What the app needs for a donor's donation history.
///
/// MockDonationRepository keeps it in memory; SupabaseDonationRepository
/// stores it in the `donations` table.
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

  /// Records the donation behind a "Yes" to "Did you donate?" for request
  /// [requestId], and returns it. [place] is the request's hospital.
  ///
  /// Same rules and profile update as [addDonation]. Only
  /// MockInterestRepository calls this. In Supabase the database records
  /// the donation itself (answer_donate_question), so
  /// SupabaseDonationRepository refuses it.
  Future<Donation> recordInterestDonation({
    required String donorId,
    required DateTime date,
    String? place,
    String? requestId,
  });
}

/// Thrown when saving a donation fails. [message] is safe to show.
class DonationException implements Exception {
  const DonationException(this.message);

  final String message;

  @override
  String toString() => 'DonationException: $message';
}
