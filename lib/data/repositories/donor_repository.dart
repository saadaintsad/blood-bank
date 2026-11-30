import '../../models/donor.dart';
import '../../models/donor_search_filters.dart';
import '../../models/donor_search_result.dart';

/// What the app needs to save, load and search donor profiles.
///
/// MockDonorRepository keeps profiles in memory; SupabaseDonorRepository
/// stores them in the `donor_profiles` table (see auth_repository.dart for
/// why we use interfaces).
abstract class DonorRepository {
  /// Saves a new donor profile for [DonorProfile.userId] and returns it.
  /// Throws [DonorException] if that user is already a donor.
  Future<DonorProfile> registerDonor(DonorProfile profile);

  /// The donor profile of [userId], or null if they are not a donor.
  Future<DonorProfile?> getProfile(String userId);

  /// Donors matching [filters], already in Find Blood order.
  ///
  /// Includes every compatible blood group. Leaves out Red donors, donors
  /// in their 3-hour "I'm Interested" window and the viewer's own profile
  /// ([viewerId]).
  Future<List<DonorSearchResult>> searchDonors(
    DonorSearchFilters filters, {
    required String viewerId,
  });

  /// The phone number of donor [donorId], or null when [viewerId] may not
  /// see it. Only viewers with an open blood request may, and only for
  /// Green or Yellow donors (the future `donor_contacts` RLS rule).
  Future<String?> getDonorPhone(String donorId, {required String viewerId});

  /// Switches donor [userId] between available ([available] true) and Not
  /// available (Red). Switching on lets the last donation date decide
  /// between Green and Yellow. Returns the updated profile.
  Future<DonorProfile> setAvailable(String userId, {required bool available});

  /// Changes where donor [userId] lives (Edit profile). An empty
  /// [extraLocationDetails] is saved as "none". Returns the updated profile.
  Future<DonorProfile> updateLocation(
    String userId, {
    required String district,
    required String area,
    String? extraLocationDetails,
  });

  /// Turns blood request alerts on or off for donor [userId]. It never
  /// changes their availability: the two switches are independent.
  Future<DonorProfile> setReceiveAlerts(
    String userId, {
    required bool receiveAlerts,
  });
}

/// Thrown when saving a donor profile fails. [message] is safe to show.
class DonorException implements Exception {
  const DonorException(this.message);

  final String message;

  @override
  String toString() => 'DonorException: $message';
}
