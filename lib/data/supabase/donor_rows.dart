/// Converts between database rows and the app's models for the
/// `donor_profiles` and `donations` tables and the `search_donors`
/// function (supabase/migrations/20261201000000_donors.sql).
///
/// Pure functions with no network calls, so they are easy to unit test.
/// A "row" is the `Map<String, dynamic>` the Supabase client returns,
/// with column names as keys.
library;

import '../../models/donation.dart';
import '../../models/donor.dart';
import '../../models/donor_search_result.dart';
import '../../models/enums.dart';
import '../../utils/eligibility.dart';

/// The columns the app reads from `donor_profiles`.
const String donorProfileColumns =
    'user_id, blood_group, gender, date_of_birth, district, area, '
    'extra_location_details, receive_alerts, is_available, '
    'last_donation_date';

/// The columns the app reads from `donations`.
const String donationColumns =
    'id, donor_id, donated_on, source, place, note, request_id';

/// A date as Postgres `date` text, e.g. 2026-11-30. The time of day is
/// dropped.
String dateToSql(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// A Postgres `date` text ("2026-11-30") as a local DateTime at midnight.
DateTime dateFromSql(String text) => dateOnly(DateTime.parse(text));

/// Like [dateFromSql], but null stays null.
DateTime? optionalDateFromSql(Object? text) =>
    text == null ? null : dateFromSql(text as String);

/// The enum value whose `name` matches [text], e.g. 'male' → Gender.male.
/// `byName` throws if nothing matches, which would mean the database and
/// the app disagree: a bug we want to notice.
Gender genderFromSql(String text) => Gender.values.byName(text);

DonationSource donationSourceFromSql(String text) =>
    DonationSource.values.byName(text);

/// The text `search_donors` returns for a status.
DonorStatus donorStatusFromSql(String text) {
  return switch (text) {
    'available' => DonorStatus.available,
    'recently_donated' => DonorStatus.recentlyDonated,
    'not_available' => DonorStatus.notAvailable,
    _ => throw FormatException('Unknown donor status: $text'),
  };
}

/// A `donor_profiles` row as a [DonorProfile].
///
/// Only Red is stored (is_available = false). Green or Yellow is worked
/// out from the last donation date on [today], as the database does.
DonorProfile donorProfileFromRow(Map<String, dynamic> row, DateTime today) {
  final gender = genderFromSql(row['gender'] as String);
  final lastDonation = optionalDateFromSql(row['last_donation_date']);
  final isAvailable = row['is_available'] as bool;
  return DonorProfile(
    userId: row['user_id'] as String,
    bloodGroup: row['blood_group'] as String,
    gender: gender,
    dateOfBirth: dateFromSql(row['date_of_birth'] as String),
    district: row['district'] as String,
    area: row['area'] as String,
    extraLocationDetails: row['extra_location_details'] as String?,
    lastDonationDate: lastDonation,
    receiveAlerts: row['receive_alerts'] as bool,
    status: isAvailable
        ? startingStatus(lastDonation, gender, today)
        : DonorStatus.notAvailable,
  );
}

/// The row to insert into `donor_profiles` when [profile] registers.
///
/// There is no status column to send: a new donor is always available
/// (is_available defaults to true) and the date decides Green or Yellow.
Map<String, dynamic> donorProfileInsertRow(DonorProfile profile) {
  final extra = profile.extraLocationDetails?.trim() ?? '';
  final lastDonation = profile.lastDonationDate;
  return {
    'user_id': profile.userId,
    'blood_group': profile.bloodGroup,
    'gender': profile.gender.name,
    'date_of_birth': dateToSql(profile.dateOfBirth),
    'district': profile.district,
    'area': profile.area.trim(),
    'extra_location_details': extra.isEmpty ? null : extra,
    'receive_alerts': profile.receiveAlerts,
    'last_donation_date': lastDonation == null ? null : dateToSql(lastDonation),
  };
}

/// A `donations` row as a [Donation]. request_id is set only on donations
/// recorded through "I'm Interested".
Donation donationFromRow(Map<String, dynamic> row) {
  return Donation(
    id: row['id'] as String,
    donorId: row['donor_id'] as String,
    date: dateFromSql(row['donated_on'] as String),
    source: donationSourceFromSql(row['source'] as String),
    place: row['place'] as String?,
    note: row['note'] as String?,
    requestId: row['request_id'] as String?,
  );
}

/// One row returned by the `search_donors` database function.
DonorSearchResult searchResultFromRow(Map<String, dynamic> row) {
  return DonorSearchResult(
    donorId: row['donor_id'] as String,
    name: row['name'] as String,
    bloodGroup: row['blood_group'] as String,
    district: row['district'] as String,
    area: row['area'] as String,
    gender: genderFromSql(row['gender'] as String),
    status: donorStatusFromSql(row['status'] as String),
    daysUntilAvailable: row['days_until_available'] as int,
    isExactMatch: row['is_exact_match'] as bool,
  );
}
