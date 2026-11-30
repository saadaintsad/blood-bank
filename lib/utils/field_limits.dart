/// Longest text each free-text field may hold.
///
/// Each number matches a `check (char_length(...) <= N)` in the Supabase
/// migrations, so the form stops typing before the database would refuse
/// the text. Change both together. Request fields (patient name, hospital,
/// notes) live in request_rules.dart, the donation note in
/// donation_history.dart.
library;

/// donor_profiles.district (20261201000000_donors.sql) and
/// blood_requests.district (20261202000000_requests.sql). District is
/// picked from bangladeshDistricts, never typed, so no field uses it; a
/// test checks every district name fits.
const int maxDistrictLength = 50;

/// donor_profiles.area (20261201000000_donors.sql).
const int maxAreaLength = 100;

/// donor_profiles.extra_location_details (20261201000000_donors.sql).
const int maxExtraLocationLength = 300;

/// donations.place, the "Hospital or place" of a donation
/// (20261201000000_donors.sql).
const int maxPlaceLength = 200;
