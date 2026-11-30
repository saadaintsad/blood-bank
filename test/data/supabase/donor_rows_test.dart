import 'package:bloodbank/data/supabase/donor_rows.dart';
import 'package:bloodbank/models/donor.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 11, 30);

  /// A donor_profiles row as Supabase returns it.
  Map<String, dynamic> profileRow({
    bool isAvailable = true,
    String? lastDonation,
    String gender = 'male',
  }) => {
    'user_id': 'abc',
    'blood_group': 'O-',
    'gender': gender,
    'date_of_birth': '2000-01-15',
    'district': 'Dhaka',
    'area': 'Sample Area',
    'extra_location_details': null,
    'receive_alerts': true,
    'is_available': isAvailable,
    'last_donation_date': lastDonation,
  };

  group('dates', () {
    test('are sent as YYYY-MM-DD without the time', () {
      expect(dateToSql(DateTime(2026, 3, 5, 18, 30)), '2026-03-05');
    });

    test('are read as local midnight', () {
      expect(dateFromSql('2026-03-05'), DateTime(2026, 3, 5));
      expect(optionalDateFromSql(null), isNull);
    });
  });

  group('donor profile row', () {
    test('reads every field', () {
      final profile = donorProfileFromRow(profileRow(), today);
      expect(profile.userId, 'abc');
      expect(profile.bloodGroup, 'O-');
      expect(profile.gender, Gender.male);
      expect(profile.dateOfBirth, DateTime(2000, 1, 15));
      expect(profile.area, 'Sample Area');
      expect(profile.extraLocationDetails, isNull);
      expect(profile.lastDonationDate, isNull);
      expect(profile.receiveAlerts, isTrue);
    });

    test('never donated and available is Green', () {
      final profile = donorProfileFromRow(profileRow(), today);
      expect(profile.status, DonorStatus.available);
    });

    test('a recent donation makes it Yellow, worked out on read', () {
      // Men wait 84 days: 10 days ago is Yellow, 84 days ago is Green.
      final recent = donorProfileFromRow(
        profileRow(lastDonation: '2026-11-20'),
        today,
      );
      expect(recent.status, DonorStatus.recentlyDonated);

      final over = donorProfileFromRow(
        profileRow(lastDonation: '2026-09-07'),
        today,
      );
      expect(over.status, DonorStatus.available);
    });

    test('women wait longer than men for the same date', () {
      final profile = donorProfileFromRow(
        profileRow(lastDonation: '2026-09-07', gender: 'female'),
        today,
      );
      expect(profile.status, DonorStatus.recentlyDonated);
    });

    test('is_available false is Red whatever the date', () {
      final profile = donorProfileFromRow(
        profileRow(isAvailable: false, lastDonation: '2026-11-20'),
        today,
      );
      expect(profile.status, DonorStatus.notAvailable);
    });

    test('the insert row trims text and sends no status', () {
      final row = donorProfileInsertRow(
        DonorProfile(
          userId: 'abc',
          bloodGroup: 'AB+',
          gender: Gender.other,
          dateOfBirth: DateTime(1999, 12, 31),
          district: 'Khulna',
          area: '  Sample Area ',
          extraLocationDetails: '   ',
          lastDonationDate: DateTime(2026, 1, 2),
          status: DonorStatus.available,
        ),
      );
      expect(row, {
        'user_id': 'abc',
        'blood_group': 'AB+',
        'gender': 'other',
        'date_of_birth': '1999-12-31',
        'district': 'Khulna',
        'area': 'Sample Area',
        'extra_location_details': null,
        'receive_alerts': true,
        'last_donation_date': '2026-01-02',
      });
    });
  });

  test('a donation row becomes a Donation', () {
    final donation = donationFromRow({
      'id': 'd1',
      'donor_id': 'abc',
      'donated_on': '2026-11-01',
      'source': 'interest',
      'place': 'Sample Hospital',
      'note': null,
    });
    expect(donation.id, 'd1');
    expect(donation.date, DateTime(2026, 11, 1));
    expect(donation.source, DonationSource.interest);
    expect(donation.place, 'Sample Hospital');
    expect(donation.note, isNull);
    expect(donation.requestId, isNull);
  });

  test('a donation row keeps the request it was for', () {
    final donation = donationFromRow({
      'id': 'd2',
      'donor_id': 'abc',
      'donated_on': '2026-11-01',
      'source': 'interest',
      'place': null,
      'note': null,
      'request_id': 'req-1',
    });
    expect(donation.requestId, 'req-1');
  });

  group('search_donors row', () {
    Map<String, dynamic> row(String status, int days) => {
      'donor_id': 'abc',
      'name': 'Sample Name',
      'blood_group': 'O+',
      'district': 'Dhaka',
      'area': 'Sample Area',
      'gender': 'female',
      'status': status,
      'days_until_available': days,
      'is_exact_match': false,
    };

    test('maps a Yellow donor with days left', () {
      final result = searchResultFromRow(row('recently_donated', 12));
      expect(result.status, DonorStatus.recentlyDonated);
      expect(result.statusLabel, 'Available in 12 days');
      expect(result.gender, Gender.female);
      expect(result.isExactMatch, isFalse);
    });

    test('maps every status text', () {
      expect(donorStatusFromSql('available'), DonorStatus.available);
      expect(donorStatusFromSql('not_available'), DonorStatus.notAvailable);
      expect(() => donorStatusFromSql('purple'), throwsFormatException);
    });
  });
}
