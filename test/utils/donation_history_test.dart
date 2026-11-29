import 'package:bloodbank/models/donation.dart';
import 'package:bloodbank/models/donor.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:bloodbank/utils/donation_history.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 11, 29);

  Donation donation(String id, DateTime date) => Donation(
    id: id,
    donorId: 'donor-1',
    date: date,
    source: DonationSource.manual,
  );

  DonorProfile profile({DateTime? lastDonation, DonorStatus? status}) {
    return DonorProfile(
      userId: 'donor-1',
      bloodGroup: 'O+',
      gender: Gender.female, // 112-day waiting period.
      dateOfBirth: DateTime(2000, 1, 1),
      district: 'Dhaka',
      area: 'Badda',
      lastDonationDate: lastDonation,
      status: status ?? DonorStatus.available,
    );
  }

  group('totals', () {
    final donations = [
      donation('a', DateTime(2025, 3, 1)),
      donation('b', DateTime(2026, 4, 2)),
      donation('c', DateTime(2025, 9, 9)),
    ];

    test('every entry counts toward the total', () {
      expect(totalDonations(donations), 3);
      expect(totalDonations(const []), 0);
    });

    test('the latest date is the newest donation', () {
      expect(latestDonationDate(donations), DateTime(2026, 4, 2));
      expect(latestDonationDate(const []), isNull);
    });

    test('newestFirst sorts by date and keeps same-day order', () {
      final sameDay = donation('d', DateTime(2026, 4, 2));
      final sorted = newestFirst([...donations, sameDay]);
      expect(sorted.map((d) => d.id), ['b', 'd', 'c', 'a']);
    });
  });

  group('donationDateError', () {
    test('the date is required', () {
      expect(donationDateError(null, today), isNotNull);
    });

    test('today is fine, even with a time of day', () {
      expect(donationDateError(DateTime(2026, 11, 29, 23), today), isNull);
    });

    test('tomorrow is in the future', () {
      expect(donationDateError(DateTime(2026, 11, 30), today), isNotNull);
    });
  });

  group('profileAfterDonation', () {
    test('a recent donation makes a Green donor Yellow', () {
      final updated = profileAfterDonation(profile(), today, today);
      expect(updated.status, DonorStatus.recentlyDonated);
      expect(updated.lastDonationDate, today);
    });

    test('an old donation keeps the newer last donation date', () {
      final before = profile(lastDonation: DateTime(2026, 10, 1));
      final updated = profileAfterDonation(before, DateTime(2025, 1, 1), today);
      expect(updated.lastDonationDate, DateTime(2026, 10, 1));
    });

    test('a donation past the waiting period leaves them Green', () {
      final updated = profileAfterDonation(
        profile(),
        DateTime(2026, 1, 1),
        today,
      );
      expect(updated.status, DonorStatus.available);
    });

    test('Red stays Red, but the date is still saved', () {
      final red = profile(status: DonorStatus.notAvailable);
      final updated = profileAfterDonation(red, today, today);
      expect(updated.status, DonorStatus.notAvailable);
      expect(updated.lastDonationDate, today);

      // Switching back on: the saved date makes them Yellow.
      final back = profileWithAvailability(
        updated,
        available: true,
        today: today,
      );
      expect(back.status, DonorStatus.recentlyDonated);
    });
  });

  group('profileWithAvailability', () {
    test('switching off sets Red', () {
      final off = profileWithAvailability(
        profile(),
        available: false,
        today: today,
      );
      expect(off.status, DonorStatus.notAvailable);
    });

    test('switching on without recent donations is Green', () {
      final on = profileWithAvailability(
        profile(status: DonorStatus.notAvailable),
        available: true,
        today: today,
      );
      expect(on.status, DonorStatus.available);
    });
  });
}
