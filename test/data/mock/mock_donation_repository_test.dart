import 'package:bloodbank/data/mock/mock_donation_repository.dart';
import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/data/repositories/donation_repository.dart';
import 'package:bloodbank/models/donor.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MockStore store;
  late MockDonationRepository donations;
  late MockDonorRepository donors;

  final today = DateTime(2026, 11, 28);

  setUp(() {
    store = MockStore(today: today, now: DateTime(2026, 11, 28, 10));
    donations = MockDonationRepository(store, delay: Duration.zero);
    donors = MockDonorRepository(store, delay: Duration.zero);
  });

  group('registration date is the first entry', () {
    test('a sample donor starts with their last donation', () async {
      // Nusrat (donor-3) gave 240 days before today.
      final list = await donations.getDonations('donor-3');
      expect(list, hasLength(1));
      expect(list.single.source, DonationSource.registration);
      expect(list.single.date, DateTime(2026, 4, 2));
    });

    test('"Never donated" starts with an empty history', () async {
      expect(await donations.getDonations('user-2'), isEmpty);
    });

    test('registering with a last donation date adds it', () async {
      await donors.registerDonor(
        DonorProfile(
          userId: 'user-1',
          bloodGroup: 'A-',
          gender: Gender.male,
          dateOfBirth: DateTime(2001, 5, 5),
          district: 'Dhaka',
          area: 'Mirpur',
          lastDonationDate: DateTime(2026, 6, 1),
          status: DonorStatus.available,
        ),
      );
      final list = await donations.getDonations('user-1');
      expect(list.single.source, DonationSource.registration);
      expect(list.single.date, DateTime(2026, 6, 1));
    });
  });

  group('Add donation', () {
    test('adds to the total, newest first, and makes them Yellow', () async {
      await donations.addDonation(
        donorId: 'donor-3',
        date: DateTime(2026, 11, 27),
        place: '  Sample Hospital ',
        note: '',
      );

      final list = await donations.getDonations('donor-3');
      expect(list, hasLength(2));
      expect(list.first.date, DateTime(2026, 11, 27));
      expect(list.first.source, DonationSource.manual);
      expect(list.first.place, 'Sample Hospital'); // Trimmed.
      expect(list.first.note, isNull); // Blank saved as nothing.

      final profile = store.donorProfilesByUserId['donor-3']!;
      expect(profile.lastDonationDate, DateTime(2026, 11, 27));
      expect(profile.status, DonorStatus.recentlyDonated);
    });

    test('an older donation adds to the total only', () async {
      await donations.addDonation(
        donorId: 'donor-3',
        date: DateTime(2024, 1, 10),
      );

      expect(await donations.getDonations('donor-3'), hasLength(2));
      final profile = store.donorProfilesByUserId['donor-3']!;
      expect(profile.lastDonationDate, DateTime(2026, 4, 2));
    });

    test('a Red donor stays Red', () async {
      await donors.setAvailable('user-2', available: false);
      await donations.addDonation(donorId: 'user-2', date: today);

      final profile = store.donorProfilesByUserId['user-2']!;
      expect(profile.status, DonorStatus.notAvailable);
      expect(profile.lastDonationDate, today);
    });

    test('a date in the future is refused', () {
      expect(
        donations.addDonation(donorId: 'donor-3', date: DateTime(2026, 11, 29)),
        throwsA(isA<DonationException>()),
      );
    });

    test('only donors can add donations', () {
      expect(
        donations.addDonation(donorId: 'user-1', date: today),
        throwsA(isA<DonationException>()),
      );
    });
  });

  group('Donation from "Did you donate?"', () {
    test('is saved as Through Reddify and makes them Yellow', () async {
      final donation = await donations.recordInterestDonation(
        donorId: 'user-2',
        date: DateTime(2026, 11, 27),
        place: '  Sample Hospital ',
        requestId: 'request-1',
      );

      expect(donation.source, DonationSource.interest);
      expect(donation.place, 'Sample Hospital');
      expect(donation.requestId, 'request-1');
      final profile = store.donorProfilesByUserId['user-2']!;
      expect(profile.lastDonationDate, DateTime(2026, 11, 27));
      expect(profile.status, DonorStatus.recentlyDonated);
    });

    test('follows the same rules as Add donation', () {
      expect(
        donations.recordInterestDonation(
          donorId: 'user-2',
          date: DateTime(2026, 11, 29),
        ),
        throwsA(isA<DonationException>()),
      );
      expect(
        donations.recordInterestDonation(
          donorId: 'user-1', // Sample Seeker is not a donor.
          date: DateTime(2026, 11, 27),
        ),
        throwsA(isA<DonationException>()),
      );
    });
  });
}
