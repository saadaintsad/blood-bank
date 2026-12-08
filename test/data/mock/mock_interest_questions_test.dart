import 'package:bloodbank/data/mock/mock_donation_repository.dart';
import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_interest_repository.dart';
import 'package:bloodbank/data/mock/mock_request_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/data/repositories/interest_repository.dart';
import 'package:bloodbank/models/donor_search_filters.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:bloodbank/models/new_blood_request.dart';
import 'package:flutter_test/flutter_test.dart';

/// "Did you donate?" in MockInterestRepository (walkthrough Scenes 7–8).
void main() {
  late MockStore store;
  late MockInterestRepository interests;
  late MockRequestRepository requests;
  late MockDonorRepository donors;
  late MockDonationRepository donations;

  // request-1 is B+ in Dhaka, needed on 29 Nov, so a tap on 28 Nov is
  // asked at 8 PM on 29 Nov. Sample Donor (user-2, O+) can give to it.
  final today = DateTime(2026, 11, 28);
  final morning = DateTime(2026, 11, 28, 10);
  final askedAt = DateTime(2026, 11, 29, 20);

  setUp(() {
    store = MockStore(today: today, now: morning);
    interests = MockInterestRepository(store, delay: Duration.zero);
    requests = MockRequestRepository(store, delay: Duration.zero);
    donors = MockDonorRepository(store, delay: Duration.zero);
    donations = MockDonationRepository(store, delay: Duration.zero);
  });

  Future<bool> appearsInSearch(String donorId) async {
    final results = await donors.searchDonors(
      const DonorSearchFilters(bloodGroup: 'B+', district: 'Dhaka'),
      viewerId: 'user-1',
    );
    return results.any((donor) => donor.donorId == donorId);
  }

  /// Sample Donor taps on request-1 and returns the new response id.
  Future<String> tapOnRequestOne() async {
    final response = await interests.expressInterest(
      'request-1',
      donorId: 'user-2',
    );
    return response.id;
  }

  group('the sample question', () {
    test('Sample Donor has one old question, past its 24 hours', () async {
      final questions = await interests.getDonateQuestions('user-2');
      expect(questions, hasLength(1));
      expect(questions.single.request.id, 'request-3');
    });

    test('it does not stop them responding to request-1', () async {
      expect(await tapOnRequestOne(), isNotEmpty);
    });
  });

  group('question timing', () {
    test('no new question before 8 PM on the required date', () async {
      await tapOnRequestOne();
      store.now = DateTime(2026, 11, 29, 19, 59);

      final questions = await interests.getDonateQuestions('user-2');
      expect(questions.map((q) => q.request.id), ['request-3']);
    });

    test('from 8 PM it is listed, oldest question first', () async {
      await tapOnRequestOne();
      store.now = askedAt;

      final questions = await interests.getDonateQuestions('user-2');
      expect(questions.map((q) => q.request.id), ['request-3', 'request-1']);
    });

    test('hidden from search while waiting, back after 24 hours', () async {
      await tapOnRequestOne();

      store.now = DateTime(2026, 11, 29, 9); // Between window and question.
      expect(await appearsInSearch('user-2'), isTrue);
      store.now = DateTime(2026, 11, 30, 19, 59);
      expect(await appearsInSearch('user-2'), isFalse);
      store.now = DateTime(2026, 11, 30, 20);
      expect(await appearsInSearch('user-2'), isTrue);

      // The question stays, so they can still answer.
      final questions = await interests.getDonateQuestions('user-2');
      expect(questions.map((q) => q.request.id), contains('request-1'));
    });

    test("while waiting they can't respond to another request", () async {
      await tapOnRequestOne();
      final other = await requests.createRequest(
        NewBloodRequest(
          ownerId: 'user-1',
          patientName: 'Test Patient',
          bloodGroup: 'O+',
          unitsNeeded: 1,
          hospital: 'Test Hospital',
          district: 'Dhaka',
          requiredDate: DateTime(2026, 12, 1),
          contactPhone: '01700000001',
        ),
      );
      store.now = DateTime(2026, 11, 29, 21);

      expect(
        interests.expressInterest(other.id, donorId: 'user-2'),
        throwsA(
          isA<InterestException>().having(
            (error) => error.message,
            'message',
            contains('Dashboard'),
          ),
        ),
      );
    });
  });

  group('answering', () {
    test('Yes records the donation and makes them Yellow', () async {
      final id = await tapOnRequestOne();
      store.now = DateTime(2026, 11, 29, 21);

      await interests.answerDonateQuestion(
        id,
        donorId: 'user-2',
        donated: true,
        donationDate: DateTime(2026, 11, 29),
      );

      final list = await donations.getDonations('user-2');
      expect(list.single.source, DonationSource.interest);
      expect(list.single.date, DateTime(2026, 11, 29));
      expect(list.single.place, 'Sample Hospital');
      final profile = store.donorProfilesByUserId['user-2']!;
      expect(profile.status, DonorStatus.recentlyDonated);
      expect(profile.lastDonationDate, DateTime(2026, 11, 29));

      final questions = await interests.getDonateQuestions('user-2');
      expect(questions.map((q) => q.request.id), isNot(contains('request-1')));
    });

    test('Yes on a Red donor records it but keeps Red', () async {
      final id = await tapOnRequestOne();
      await donors.setAvailable('user-2', available: false);
      store.now = DateTime(2026, 11, 29, 21);

      await interests.answerDonateQuestion(
        id,
        donorId: 'user-2',
        donated: true,
        donationDate: DateTime(2026, 11, 29),
      );

      final profile = store.donorProfilesByUserId['user-2']!;
      expect(profile.status, DonorStatus.notAvailable);
      expect(profile.lastDonationDate, DateTime(2026, 11, 29));
      expect(await donations.getDonations('user-2'), hasLength(1));
    });

    test('No changes nothing and makes them visible again', () async {
      final id = await tapOnRequestOne();
      store.now = DateTime(2026, 11, 29, 21);
      expect(await appearsInSearch('user-2'), isFalse);

      await interests.answerDonateQuestion(
        id,
        donorId: 'user-2',
        donated: false,
      );

      expect(await donations.getDonations('user-2'), isEmpty);
      final profile = store.donorProfilesByUserId['user-2']!;
      expect(profile.status, DonorStatus.available);
      expect(await appearsInSearch('user-2'), isTrue);
    });

    test('a late Yes still works after the 24 hours (Mitu)', () async {
      // Mitu (donor-4) tapped on request-1; the seeker marks it Fulfilled.
      store.now = DateTime(2026, 11, 28, 11);
      await requests.closeRequest(
        'request-1',
        userId: 'user-3',
        status: RequestStatus.fulfilled,
      );
      store.now = DateTime(2026, 12, 2, 9);
      final question = (await interests.getDonateQuestions('donor-4')).single;

      await interests.answerDonateQuestion(
        question.response.id,
        donorId: 'donor-4',
        donated: true,
        donationDate: DateTime(2026, 11, 28),
      );

      expect(await donations.getDonations('donor-4'), hasLength(1));
      expect(await interests.getDonateQuestions('donor-4'), isEmpty);
    });

    test('Yes refused for a date before the day of the tap', () async {
      final id = await tapOnRequestOne(); // 28 Nov, 10 AM
      store.now = DateTime(2026, 11, 29, 21);

      await expectLater(
        interests.answerDonateQuestion(
          id,
          donorId: 'user-2',
          donated: true,
          donationDate: DateTime(2026, 11, 27),
        ),
        throwsA(
          isA<InterestException>().having(
            (error) => error.message,
            'message',
            "The date can't be before the day you tapped I'm Interested.",
          ),
        ),
      );
      expect(await donations.getDonations('user-2'), isEmpty);

      // The tap day itself is fine.
      await interests.answerDonateQuestion(
        id,
        donorId: 'user-2',
        donated: true,
        donationDate: DateTime(2026, 11, 28),
      );
      expect(await donations.getDonations('user-2'), hasLength(1));
    });

    test('refused before the question time', () async {
      final id = await tapOnRequestOne();
      expect(
        interests.answerDonateQuestion(id, donorId: 'user-2', donated: false),
        throwsA(isA<InterestException>()),
      );
    });

    test('refused twice, for someone else, or with a future date', () async {
      final id = await tapOnRequestOne();
      store.now = DateTime(2026, 11, 29, 21);

      expect(
        interests.answerDonateQuestion(
          id,
          donorId: 'user-2',
          donated: true,
          donationDate: DateTime(2026, 11, 30),
        ),
        throwsA(isA<InterestException>()),
      );
      expect(
        interests.answerDonateQuestion(id, donorId: 'donor-3', donated: false),
        throwsA(isA<InterestException>()),
      );

      await interests.answerDonateQuestion(
        id,
        donorId: 'user-2',
        donated: false,
      );
      expect(
        interests.answerDonateQuestion(id, donorId: 'user-2', donated: false),
        throwsA(isA<InterestException>()),
      );
    });
  });

  // The bug report: a donor tapped, the seeker marked the request
  // Fulfilled, and the donor answered No, all inside the 3 hours. They
  // must be back in search at once and free to respond again.
  group('closing and answering inside the 3 hours', () {
    final tappedAt = morning; // 10 AM
    final closedAt = DateTime(2026, 11, 28, 10, 30);
    final answeredAt = DateTime(2026, 11, 28, 10, 45);

    /// Sample Donor taps, then Sample Requester closes request-1.
    Future<String> tapThenClose(RequestStatus status) async {
      store.now = tappedAt;
      final id = await tapOnRequestOne();
      store.now = closedAt;
      await requests.closeRequest(
        'request-1',
        userId: 'user-3',
        status: status,
      );
      return id;
    }

    /// A new open B+ request from Sample Seeker, like the second post in
    /// the bug report.
    Future<String> postAgain() async {
      final request = await requests.createRequest(
        NewBloodRequest(
          ownerId: 'user-1',
          patientName: 'Test Patient',
          bloodGroup: 'B+',
          unitsNeeded: 1,
          hospital: 'Test Hospital',
          district: 'Dhaka',
          requiredDate: DateTime(2026, 11, 30),
          contactPhone: '01700000001',
        ),
      );
      return request.id;
    }

    test('Fulfilled then No: back in search and can tap again', () async {
      final id = await tapThenClose(RequestStatus.fulfilled);
      store.now = answeredAt;

      await interests.answerDonateQuestion(
        id,
        donorId: 'user-2',
        donated: false,
      );

      expect(await appearsInSearch('user-2'), isTrue);
      final profile = store.donorProfilesByUserId['user-2']!;
      expect(profile.status, DonorStatus.available);

      final newRequestId = await postAgain();
      final response = await interests.expressInterest(
        newRequestId,
        donorId: 'user-2',
      );
      expect(response.requestId, newRequestId);
    });

    test('Fulfilled then Yes: shows in search as Yellow', () async {
      final id = await tapThenClose(RequestStatus.fulfilled);
      store.now = answeredAt;

      await interests.answerDonateQuestion(
        id,
        donorId: 'user-2',
        donated: true,
        donationDate: DateTime(2026, 11, 28),
      );

      final results = await donors.searchDonors(
        const DonorSearchFilters(bloodGroup: 'B+', district: 'Dhaka'),
        viewerId: 'user-1',
      );
      final sampleDonor = results.singleWhere((d) => d.donorId == 'user-2');
      expect(sampleDonor.status, DonorStatus.recentlyDonated);
    });

    test('Fulfilled, not answered yet: still hidden', () async {
      await tapThenClose(RequestStatus.fulfilled);
      store.now = answeredAt;
      expect(await appearsInSearch('user-2'), isFalse);

      // Past the 3 hours the open question still hides them (24 h).
      store.now = DateTime(2026, 11, 28, 14);
      expect(await appearsInSearch('user-2'), isFalse);
    });

    test('Cancelled: visible at once, no question (unchanged)', () async {
      await tapThenClose(RequestStatus.cancelled);
      expect(await appearsInSearch('user-2'), isTrue);

      final questions = await interests.getDonateQuestions('user-2');
      expect(questions.map((q) => q.request.id), isNot(contains('request-1')));
    });
  });
}
