import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../models/donate_question.dart';
import '../../models/donor_response.dart';
import '../../models/interested_donor.dart';
import '../../utils/donate_question_rules.dart';
import '../../utils/interest_rules.dart';
import '../repositories/interest_repository.dart';
import 'database_error_messages.dart';
import 'donor_rows.dart' show dateToSql;
import 'interest_rows.dart';
import 'request_rows.dart' show isUuid;

/// "I'm Interested" responses stored in the Supabase `donor_responses`
/// table (supabase/migrations/20261203000000_interests.sql).
///
/// Donors read only their own responses (Row Level Security). Nothing is
/// written directly: express_interest() and answer_donate_question()
/// check every rule in the database, and closing a request updates its
/// responses in a trigger. The database functions know who is logged in,
/// so donorId and viewerId aren't sent to them.
class SupabaseInterestRepository implements InterestRepository {
  SupabaseInterestRepository(this._client, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final supabase.SupabaseClient _client;

  /// Gives the current time, for the 3-hour and 24-hour rules.
  final DateTime Function() _clock;

  @override
  Future<DonorResponse> expressInterest(
    String requestId, {
    required String donorId,
  }) {
    if (!isUuid(requestId)) {
      return Future.error(
        const InterestException('This request is no longer open.'),
      );
    }
    return _guard(() async {
      // A function that returns one table row comes back as a map.
      final row = await _client.rpc<Map<String, dynamic>>(
        'express_interest',
        params: {'p_request_id': requestId},
      );
      return responseFromRow(row);
    });
  }

  @override
  Future<DonorResponse?> getActiveResponse(String donorId) {
    return _guard(() async {
      final now = _clock();
      // Only rows that could still block: unanswered ones, and ones
      // tapped in the last 3 hours (an early Fulfilled can be answered
      // inside the window). The same rule as the mock then picks one.
      final windowStart = now.subtract(interestHiddenPeriod).toUtc();
      final rows = await _client
          .from('donor_responses')
          .select(responseColumns)
          .eq('donor_id', donorId)
          .or(
            'answered_at.is.null,'
            'tapped_at.gt.${windowStart.toIso8601String()}',
          );
      return blockingResponseOf(rows.map(responseFromRow), donorId, now);
    });
  }

  @override
  Future<DonorResponse?> getResponse(
    String requestId, {
    required String donorId,
  }) {
    // A mock id (e.g. 'request-1') can't be in the table.
    if (!isUuid(requestId)) return Future.value(null);
    return _guard(() async {
      final row = await _client
          .from('donor_responses')
          .select(responseColumns)
          .eq('request_id', requestId)
          .eq('donor_id', donorId)
          .maybeSingle(); // null instead of an error when there is none
      return row == null ? null : responseFromRow(row);
    });
  }

  @override
  Future<List<InterestedDonor>> getInterestedDonors(
    String requestId, {
    required String viewerId,
  }) {
    if (!isUuid(requestId)) return Future.value(const []);
    return _guard(() async {
      // Returns no rows unless the caller posted the request.
      final rows = await _client.rpc<List<dynamic>>(
        'get_interested_donors',
        params: {'p_request_id': requestId},
      );
      return rows
          .map((row) => interestedDonorFromRow(row as Map<String, dynamic>))
          .toList();
    });
  }

  @override
  Future<List<DonateQuestion>> getDonateQuestions(String donorId) {
    return _guard(() async {
      final now = _clock();
      // Unanswered, not cancelled, each with its request, in one query.
      final rows = await _client
          .from('donor_responses')
          .select(responseWithRequestColumns)
          .eq('donor_id', donorId)
          .isFilter('answered_at', null)
          .isFilter('ended_early_at', null)
          .order('ask_donated_at', ascending: true);
      // Keep the ones whose time has come, with the same rule as the mock.
      return rows
          .map(donateQuestionFromRow)
          .where((question) => isQuestionDue(question.response, now))
          .toList();
    });
  }

  @override
  Future<void> answerDonateQuestion(
    String responseId, {
    required String donorId,
    required bool donated,
    DateTime? donationDate,
  }) {
    return _guard(() async {
      if (donated) {
        // Checked here too so the message shows without a round trip.
        // The tap time comes from the donor's own row.
        final row = await _client
            .from('donor_responses')
            .select(responseColumns)
            .eq('id', responseId)
            .maybeSingle();
        if (row != null) {
          final dateError = interestDonationDateError(
            donationDate,
            tappedAt: responseFromRow(row).tappedAt,
            today: _clock(),
          );
          if (dateError != null) throw InterestException(dateError);
        }
      }
      // The function checks everything again. Yes also records the
      // donation (with the request's hospital and id) on the server.
      await _client.rpc<Map<String, dynamic>>(
        'answer_donate_question',
        params: {
          'p_response_id': responseId,
          'p_donated': donated,
          'p_donation_date': donated && donationDate != null
              ? dateToSql(donationDate)
              : null,
        },
      );
    });
  }

  /// Runs [action] and turns any database or network error into an
  /// [InterestException] with a message the screens can show.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on InterestException {
      rethrow; // Already friendly.
    } catch (error) {
      throw InterestException(databaseErrorMessage(error));
    }
  }
}
