import 'package:bloodbank/data/mock/mock_donation_repository.dart';
import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_interest_repository.dart';
import 'package:bloodbank/data/mock/mock_request_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/models/donor.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:bloodbank/models/new_blood_request.dart';
import 'package:flutter_test/flutter_test.dart';

/// In Supabase mode, requests and interests are mock but donor profiles
/// and donations are real. These tests stand in a second MockStore for
/// "Supabase" and check that the request and interest mocks use the
/// repositories they are given, not their own store.
void main() {
  late MockStore store; // requests and responses
  late MockStore remote; // stands in for Supabase
  late MockInterestRepository interests;
  late MockRequestRepository requests;
  late MockDonationRepository remoteDonations;

  // request-1 is B+ in Dhaka, required 29 Nov (sample data).
  final today = DateTime(2026, 11, 28);
  final morning = DateTime(2026, 11, 28, 10);
  const realDonorId = 'real-donor';

  setUp(() async {
    store = MockStore(today: today, now: morning);
    remote = MockStore(today: today, now: morning);
    final remoteDonors = MockDonorRepository(remote, delay: Duration.zero);
    remoteDonations = MockDonationRepository(remote, delay: Duration.zero);

    // A donor that exists only in the "Supabase" store.
    await remoteDonors.registerDonor(
      DonorProfile(
        userId: realDonorId,
        bloodGroup: 'O+',
        gender: Gender.male,
        dateOfBirth: DateTime(2000, 5, 5),
        district: 'Dhaka',
        area: 'Sample Area',
        status: DonorStatus.available,
      ),
    );

    interests = MockInterestRepository(
      store,
      delay: Duration.zero,
      donors: remoteDonors,
      donations: remoteDonations,
    );
    requests = MockRequestRepository(
      store,
      delay: Duration.zero,
      donors: remoteDonors,
    );
  });

  test('a donor known only to the given DonorRepository can respond', () async {
    final response = await interests.expressInterest(
      'request-1',
      donorId: realDonorId,
    );
    expect(response.donorId, realDonorId);
  });

  test('"Yes" is saved through the given DonationRepository', () async {
    final response = await interests.expressInterest(
      'request-1',
      donorId: realDonorId,
    );
    // The question is due. Both "servers" share one real clock in the app.
    store.now = DateTime(2026, 11, 29, 21);
    remote.now = store.now;

    await interests.answerDonateQuestion(
      response.id,
      donorId: realDonorId,
      donated: true,
      donationDate: DateTime(2026, 11, 29),
    );

    final history = await remoteDonations.getDonations(realDonorId);
    expect(history.single.source, DonationSource.interest);
    expect(history.single.place, 'Sample Hospital');
    expect(
      store.donationsById.values.where((d) => d.donorId == realDonorId),
      isEmpty,
    );
  });

  test('requests are read through the given RequestRepository', () async {
    // A request that exists only in the "Supabase" store.
    final remoteRequests = MockRequestRepository(remote, delay: Duration.zero);
    final realRequest = await remoteRequests.createRequest(
      NewBloodRequest(
        ownerId: 'user-1',
        patientName: 'Test Patient',
        bloodGroup: 'O+',
        unitsNeeded: 1,
        hospital: 'Test Hospital',
        district: 'Dhaka',
        requiredDate: DateTime(2026, 11, 29),
        contactPhone: '01700000001',
      ),
    );
    expect(store.requestsById.containsKey(realRequest.id), isFalse);

    final mixed = MockInterestRepository(
      store,
      delay: Duration.zero,
      requests: remoteRequests,
      donors: MockDonorRepository(remote, delay: Duration.zero),
      donations: remoteDonations,
    );
    final response = await mixed.expressInterest(
      realRequest.id,
      donorId: realDonorId,
    );

    // The response itself is kept in the mock store.
    expect(store.responsesById[response.id]?.requestId, realRequest.id);
  });

  test('applyRequestClosed ends the 3-hour window when Cancelled', () async {
    await interests.expressInterest('request-1', donorId: realDonorId);
    expect(await interests.getActiveResponse(realDonorId), isNotNull);

    // What SupabaseRequestRepository calls after closing a real request.
    store.applyRequestClosed('request-1', RequestStatus.cancelled);

    expect(await interests.getActiveResponse(realDonorId), isNull);
  });

  test('the seeker phone check asks the given DonorRepository', () async {
    expect(
      await requests.getSeekerPhone('request-1', viewerId: realDonorId),
      isNotNull,
    );
    // Sample Donor exists in both stores' sample data, Sample Seeker in
    // neither as a donor.
    expect(
      await requests.getSeekerPhone('request-1', viewerId: 'user-1'),
      isNull,
    );
  });
}
