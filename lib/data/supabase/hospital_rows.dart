/// Converts `hospitals` rows (supabase/migrations/20261208000000_hospitals.sql)
/// into [Hospital] models.
///
/// Pure functions with no network calls, so they are easy to unit test.
library;

import '../../models/hospital.dart';

/// The columns the app reads from `hospitals`.
const String hospitalColumns = 'id, name, area, district, latitude, longitude';

/// A `hospitals` row as a [Hospital].
Hospital hospitalFromRow(Map<String, dynamic> row) {
  return Hospital(
    id: row['id'] as String,
    name: row['name'] as String,
    area: row['area'] as String?,
    district: row['district'] as String,
    // JSON numbers like 90 (no decimals) arrive as int, so go through num.
    latitude: (row['latitude'] as num).toDouble(),
    longitude: (row['longitude'] as num).toDouble(),
  );
}
