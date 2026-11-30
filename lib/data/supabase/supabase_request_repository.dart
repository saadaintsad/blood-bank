import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../models/blood_request.dart';
import '../../models/enums.dart';
import '../../models/new_blood_request.dart';
import '../../utils/request_rules.dart';
import '../repositories/request_repository.dart';
import 'database_error_messages.dart';
import 'request_rows.dart';

/// Called after a request is closed, with its id and new status.
typedef RequestClosedCallback =
    void Function(String requestId, RequestStatus status);

/// Blood requests stored in the Supabase `blood_requests` table
/// (supabase/migrations/20261202000000_requests.sql).
///
/// Every logged-in user can read requests, except the contact phone.
/// The database checks the posting rules (3 live requests, date range,
/// units, notes), lets only the owner close a request, and works out
/// expiry from the required date. Phone numbers and Emergency Alerts go
/// through database functions that check who is asking.
class SupabaseRequestRepository implements RequestRepository {
  SupabaseRequestRepository(
    this._client, {
    this.onRequestClosed,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final supabase.SupabaseClient _client;

  /// Gives the current time, for working out which requests have expired.
  final DateTime Function() _clock;

  /// Told about every request closed here. "I'm Interested" responses
  /// are still mock (in MockStore), so main.dart passes
  /// `store.applyRequestClosed` to update them. Removed once responses
  /// move to the server.
  final RequestClosedCallback? onRequestClosed;

  @override
  Future<List<BloodRequest>> getOpenRequests(String userId) {
    return _guard(() async {
      final rows = await _client
          .from('blood_requests')
          .select(requestColumns)
          .eq('owner_id', userId)
          .eq('status', 'open')
          .order('created_at', ascending: false);
      return _liveOnly(rows.map(requestFromRow));
    });
  }

  @override
  Future<List<BloodRequest>> getMyRequests(String userId) {
    return _guard(() async {
      final rows = await _client
          .from('blood_requests')
          .select(requestColumns)
          .eq('owner_id', userId)
          .order('created_at', ascending: false);
      return rows.map(requestFromRow).toList();
    });
  }

  @override
  Future<BloodRequest?> getRequest(String requestId) {
    // A mock id (e.g. from an old sample response) can't be in the table.
    if (!isUuid(requestId)) return Future.value(null);
    return _guard(() async {
      final row = await _client
          .from('blood_requests')
          .select(requestColumns)
          .eq('id', requestId)
          .maybeSingle(); // null instead of an error when there is none
      return row == null ? null : requestFromRow(row);
    });
  }

  @override
  Future<List<BloodRequest>> getDistrictOpenRequests(
    String district, {
    required String viewerId,
  }) {
    return _guard(() async {
      final rows = await _client
          .from('blood_requests')
          .select(requestColumns)
          .eq('district', district)
          .eq('status', 'open')
          .neq('owner_id', viewerId)
          .order('required_date', ascending: true);
      return _liveOnly(rows.map(requestFromRow));
    });
  }

  @override
  Future<String?> getSeekerPhone(
    String requestId, {
    required String viewerId,
  }) {
    if (!isUuid(requestId)) return Future.value(null);
    return _guard(() async {
      // Returns null unless the viewer is a donor and the request is live.
      // The function knows who is logged in, so viewerId isn't sent.
      return _client.rpc<String?>(
        'get_seeker_phone',
        params: {'p_request_id': requestId},
      );
    });
  }

  @override
  Future<DateTime?> getLastEmergencyAlert(String userId) {
    return _guard(() async {
      final row = await _client
          .from('emergency_alerts')
          .select('last_sent_at')
          .eq('user_id', userId)
          .maybeSingle();
      final text = row?['last_sent_at'] as String?;
      return text == null ? null : DateTime.parse(text).toLocal();
    });
  }

  @override
  Future<DateTime> sendEmergencyAlert(
    String requestId, {
    required String userId,
  }) {
    return _guard(() async {
      // The function checks owner, live and the 15-day limit, records the
      // time and returns it. The push itself comes in the notifications
      // step.
      final sentAt = await _client.rpc<String>(
        'send_emergency_alert',
        params: {'p_request_id': requestId},
      );
      return DateTime.parse(sentAt).toLocal();
    });
  }

  @override
  Future<BloodRequest> createRequest(NewBloodRequest draft) {
    return _guard(() async {
      // The same date check as the mock, so the message shows without a
      // round trip. The database checks it (and the 3-request limit)
      // again.
      final dateError = requiredDateError(draft.requiredDate, _clock());
      if (dateError != null) throw RequestException(dateError);

      final row = await _client
          .from('blood_requests')
          .insert(requestInsertRow(draft))
          .select(requestColumns)
          .single();
      return requestFromRow(row);
    });
  }

  @override
  Future<BloodRequest> closeRequest(
    String requestId, {
    required String userId,
    required RequestStatus status,
  }) {
    if (status != RequestStatus.fulfilled &&
        status != RequestStatus.cancelled) {
      throw ArgumentError(
        'A request can only be closed as Fulfilled or '
        'Cancelled, not ${status.label}.',
      );
    }
    return _guard(() async {
      final row = await _client
          .from('blood_requests')
          .update({'status': requestStatusToSql(status)})
          .eq('id', requestId)
          .select(requestColumns)
          .maybeSingle();
      // No row: not theirs (RLS hides it from the update) or not there.
      if (row == null) {
        throw const RequestException(
          'Only the person who posted a request can close it.',
        );
      }
      onRequestClosed?.call(requestId, status);
      return requestFromRow(row);
    });
  }

  /// Keeps the requests that are Open right now. The query already asks
  /// for status 'open'; this drops the ones past their expiry time, with
  /// the same rule (isLive) as the mock and the database.
  List<BloodRequest> _liveOnly(Iterable<BloodRequest> requests) {
    final now = _clock();
    return requests.where((request) => isLive(request, now)).toList();
  }

  /// Runs [action] and turns any database or network error into a
  /// [RequestException] with a message the screens can show.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on RequestException {
      rethrow; // Already friendly.
    } catch (error) {
      throw RequestException(databaseErrorMessage(error));
    }
  }
}
