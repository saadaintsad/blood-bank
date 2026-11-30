import '../../models/donor.dart';
import '../../models/donor_search_filters.dart';
import '../../models/donor_search_result.dart';
import '../../models/enums.dart';
import '../../utils/blood_compatibility.dart';
import '../../utils/donate_question_rules.dart';
import '../../utils/donation_history.dart';
import '../../utils/donor_search.dart';
import '../../utils/eligibility.dart';
import '../repositories/donor_repository.dart';
import 'mock_store.dart';

/// Saves and searches donor profiles in a [MockStore]. No network calls.
class MockDonorRepository implements DonorRepository {
  MockDonorRepository(
    this._store, {
    this.delay = const Duration(milliseconds: 600),
  });

  final MockStore _store;

  /// Pretend server delay. Tests pass Duration.zero.
  final Duration delay;

  @override
  Future<DonorProfile> registerDonor(DonorProfile profile) async {
    await Future.delayed(delay);

    if (_store.donorProfilesByUserId.containsKey(profile.userId)) {
      throw const DonorException('You are already registered as a donor.');
    }
    _store.donorProfilesByUserId[profile.userId] = profile;
    // The last donation date counts as the first entry in their history.
    _store.addRegistrationDonation(profile);
    return profile;
  }

  @override
  Future<DonorProfile?> getProfile(String userId) async {
    await Future.delayed(delay);
    return _store.donorProfilesByUserId[userId];
  }

  @override
  Future<List<DonorSearchResult>> searchDonors(
    DonorSearchFilters filters, {
    required String viewerId,
  }) async {
    await Future.delayed(delay);

    final nameQuery = filters.name.trim().toLowerCase();
    final results = <DonorSearchResult>[];

    for (final profile in _store.donorProfilesByUserId.values) {
      // Skip anyone who doesn't match. `continue` jumps to the next donor.
      if (profile.userId == viewerId) continue;
      if (!canDonateTo(profile.bloodGroup, filters.bloodGroup)) continue;
      if (filters.district != null && profile.district != filters.district) {
        continue;
      }

      final status = currentStatus(
        profile.status,
        profile.lastDonationDate,
        profile.gender,
        _store.today,
      );
      if (status == DonorStatus.notAvailable) continue; // Red is hidden.
      if (filters.onlyAvailable && status != DonorStatus.available) continue;
      // Hidden for 3 hours after tapping "I'm Interested", so other
      // seekers don't call them while they help someone, and while
      // "Did you donate?" waits for an answer (up to 24 hours).
      final response = blockingResponseOf(
        _store.responsesById.values,
        profile.userId,
        _store.now,
      );
      if (response != null) continue;

      final user = _store.userById(profile.userId);
      if (user == null) continue;
      if (!user.name.toLowerCase().contains(nameQuery)) continue;

      results.add(
        DonorSearchResult(
          donorId: profile.userId,
          name: user.name,
          bloodGroup: profile.bloodGroup,
          district: profile.district,
          area: profile.area,
          gender: profile.gender,
          status: status,
          daysUntilAvailable: daysUntilEligible(
            profile.lastDonationDate,
            profile.gender,
            _store.today,
          ),
          isExactMatch: profile.bloodGroup == filters.bloodGroup,
        ),
      );
    }

    return sortSearchResults(results, preferredArea: filters.area);
  }

  @override
  Future<String?> getDonorPhone(
    String donorId, {
    required String viewerId,
  }) async {
    await Future.delayed(delay);

    // The same checks as get_donor_phone() in the requests migration:
    // the viewer has a live request this donor's group can give to, and
    // the donor is not Red.
    final profile = _store.donorProfilesByUserId[donorId];
    if (profile == null) return null;
    final canHelp = _store
        .liveRequestsOf(viewerId)
        .any((request) => canDonateTo(profile.bloodGroup, request.bloodGroup));
    if (!canHelp) return null;
    final status = currentStatus(
      profile.status,
      profile.lastDonationDate,
      profile.gender,
      _store.today,
    );
    if (status == DonorStatus.notAvailable) return null;
    return _store.userById(donorId)?.phone;
  }

  @override
  Future<DonorProfile> setAvailable(
    String userId, {
    required bool available,
  }) async {
    await Future.delayed(delay);
    final profile = _store.donorProfilesByUserId[userId];
    if (profile == null) {
      throw const DonorException('You are not registered as a donor.');
    }
    final updated = profileWithAvailability(
      profile,
      available: available,
      today: _store.now,
    );
    _store.donorProfilesByUserId[userId] = updated;
    return updated;
  }

  @override
  Future<DonorProfile> updateLocation(
    String userId, {
    required String district,
    required String area,
    String? extraLocationDetails,
  }) async {
    await Future.delayed(delay);
    final profile = _profileOf(userId);
    final extra = extraLocationDetails?.trim() ?? '';
    final updated = profile.withLocation(
      district: district,
      area: area.trim(),
      // Store "no extra details" as null, not as an empty string.
      extraLocationDetails: extra.isEmpty ? null : extra,
    );
    _store.donorProfilesByUserId[userId] = updated;
    return updated;
  }

  @override
  Future<DonorProfile> setReceiveAlerts(
    String userId, {
    required bool receiveAlerts,
  }) async {
    await Future.delayed(delay);
    final updated = _profileOf(userId).copyWith(receiveAlerts: receiveAlerts);
    _store.donorProfilesByUserId[userId] = updated;
    return updated;
  }

  /// The saved profile of [userId], or a DonorException for non-donors.
  DonorProfile _profileOf(String userId) {
    final profile = _store.donorProfilesByUserId[userId];
    if (profile == null) {
      throw const DonorException('You are not registered as a donor.');
    }
    return profile;
  }
}
