/// Converts between database rows and the app's models for the
/// `donor_responses` table and get_interested_donors()
/// (supabase/migrations/20261203000000_interests.sql).
///
/// Pure functions with no network calls, so they are easy to unit test.
library;

import '../../models/donate_question.dart';
import '../../models/donor_response.dart';
import '../../models/interested_donor.dart';
import 'request_rows.dart';

/// The columns the app reads from `donor_responses`.
const String responseColumns =
    'id, request_id, donor_id, tapped_at, ask_donated_at, ended_early_at, '
    'answered_at, donated';

/// [responseColumns] plus the request each response is about. PostgREST
/// follows the request_id link and puts the request row under the key
/// `blood_requests`, so one query fetches both.
const String responseWithRequestColumns =
    '$responseColumns, blood_requests($requestColumns)';

/// A `donor_responses` row (or an express_interest() result) as a
/// [DonorResponse].
DonorResponse responseFromRow(Map<String, dynamic> row) {
  return DonorResponse(
    id: row['id'] as String,
    requestId: row['request_id'] as String,
    donorId: row['donor_id'] as String,
    tappedAt: _time(row['tapped_at'])!,
    askDonatedAt: _time(row['ask_donated_at'])!,
    endedEarlyAt: _time(row['ended_early_at']),
    answeredAt: _time(row['answered_at']),
    donated: row['donated'] as bool?,
  );
}

/// A row selected with [responseWithRequestColumns] as a
/// [DonateQuestion]: the response plus its request.
DonateQuestion donateQuestionFromRow(Map<String, dynamic> row) {
  return DonateQuestion(
    response: responseFromRow(row),
    request: requestFromRow(row['blood_requests'] as Map<String, dynamic>),
  );
}

/// A get_interested_donors() row as an [InterestedDonor].
InterestedDonor interestedDonorFromRow(Map<String, dynamic> row) {
  return InterestedDonor(
    donorId: row['donor_id'] as String,
    name: row['name'] as String,
    bloodGroup: row['blood_group'] as String,
    area: row['area'] as String,
    phone: row['phone'] as String,
    tappedAt: _time(row['tapped_at'])!,
  );
}

/// A timestamptz (UTC text) in the phone's own time zone, or null.
DateTime? _time(Object? text) {
  return text == null ? null : DateTime.parse(text as String).toLocal();
}
