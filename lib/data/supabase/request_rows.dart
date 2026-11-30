/// Converts between database rows and the app's models for the
/// `blood_requests` table (supabase/migrations/20261202000000_requests.sql).
///
/// Pure functions with no network calls, so they are easy to unit test.
library;

import '../../models/blood_request.dart';
import '../../models/enums.dart';
import '../../models/new_blood_request.dart';
import 'donor_rows.dart' show dateFromSql, dateToSql;

/// The columns the app reads from `blood_requests`. contact_phone is not
/// here: users aren't allowed to read it (only get_seeker_phone() can).
const String requestColumns =
    'id, owner_id, patient_name, blood_group, units_needed, hospital, '
    'district, required_date, notes, status, created_at';

/// The text stored in the `status` column. Expired is never stored: the
/// database and the app both work it out from the required date.
String requestStatusToSql(RequestStatus status) {
  return switch (status) {
    RequestStatus.open => 'open',
    RequestStatus.fulfilled => 'fulfilled',
    RequestStatus.cancelled => 'cancelled',
    RequestStatus.expired => throw ArgumentError(
      'Expired is worked out, never saved.',
    ),
  };
}

/// The status text from the database as a [RequestStatus].
RequestStatus requestStatusFromSql(String text) {
  return switch (text) {
    'open' => RequestStatus.open,
    'fulfilled' => RequestStatus.fulfilled,
    'cancelled' => RequestStatus.cancelled,
    _ => throw FormatException('Unknown request status: $text'),
  };
}

/// A `blood_requests` row as a [BloodRequest]. contactPhone stays null.
BloodRequest requestFromRow(Map<String, dynamic> row) {
  return BloodRequest(
    id: row['id'] as String,
    ownerId: row['owner_id'] as String,
    patientName: row['patient_name'] as String,
    bloodGroup: row['blood_group'] as String,
    unitsNeeded: row['units_needed'] as int,
    hospital: row['hospital'] as String,
    district: row['district'] as String,
    requiredDate: dateFromSql(row['required_date'] as String),
    notes: row['notes'] as String?,
    status: requestStatusFromSql(row['status'] as String),
    // timestamptz comes as UTC text; toLocal() shows it in the phone's
    // own time zone.
    createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
  );
}

/// The row to insert when [draft] is posted. id, status and created_at
/// are filled in by the database.
Map<String, dynamic> requestInsertRow(NewBloodRequest draft) {
  final notes = draft.notes?.trim() ?? '';
  return {
    'owner_id': draft.ownerId,
    'patient_name': draft.patientName.trim(),
    'blood_group': draft.bloodGroup,
    'units_needed': draft.unitsNeeded,
    'hospital': draft.hospital.trim(),
    'district': draft.district,
    'required_date': dateToSql(draft.requiredDate),
    'contact_phone': draft.contactPhone,
    // Store "no notes" as null, not as an empty string.
    'notes': notes.isEmpty ? null : notes,
  };
}

/// True when [id] looks like a database id (a UUID). Mock ids such as
/// 'request-1' aren't, and asking the database about them would only
/// give an "invalid input" error.
bool isUuid(String id) {
  return RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  ).hasMatch(id);
}
