import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../models/donation.dart';
import '../../models/enums.dart';
import '../../utils/donation_history.dart';
import '../repositories/donation_repository.dart';
import 'database_error_messages.dart';
import 'donor_rows.dart';

/// Donation history stored in the Supabase `donations` table
/// (supabase/migrations/20261201000000_donors.sql).
///
/// Each donor reads and adds only their own rows (Row Level Security). A
/// database trigger moves the donor's last donation date forward on
/// every insert, so the profile and the history never disagree.
class SupabaseDonationRepository implements DonationRepository {
  SupabaseDonationRepository(this._client);

  final supabase.SupabaseClient _client;

  @override
  Future<List<Donation>> getDonations(String donorId) {
    return _guard(() async {
      // Oldest saved first, then newestFirst() sorts by date and keeps
      // same-day entries in the order they were added, like the mock.
      final rows = await _client
          .from('donations')
          .select(donationColumns)
          .eq('donor_id', donorId)
          .order('created_at', ascending: true);
      return newestFirst(rows.map(donationFromRow));
    });
  }

  @override
  Future<Donation> addDonation({
    required String donorId,
    required DateTime date,
    String? place,
    String? note,
  }) {
    return _insert(
      donorId: donorId,
      date: date,
      source: DonationSource.manual,
      place: place,
      note: note,
    );
  }

  @override
  Future<Donation> recordInterestDonation({
    required String donorId,
    required DateTime date,
    String? place,
    String? requestId,
  }) {
    // In Supabase mode requests are real, so requestId is the id of a
    // row in blood_requests and is saved as a link to it.
    return _insert(
      donorId: donorId,
      date: date,
      source: DonationSource.interest,
      place: place,
      requestId: requestId,
    );
  }

  Future<Donation> _insert({
    required String donorId,
    required DateTime date,
    required DonationSource source,
    String? place,
    String? note,
    String? requestId,
  }) {
    return _guard(() async {
      // Same check as the mock and the database, so the message matches.
      final dateError = donationDateError(date, DateTime.now());
      if (dateError != null) throw DonationException(dateError);

      try {
        final row = await _client
            .from('donations')
            .insert({
              'donor_id': donorId,
              'donated_on': dateToSql(date),
              'source': source.name,
              'place': _blankToNull(place),
              'note': _blankToNull(note),
              'request_id': requestId,
            })
            .select(donationColumns)
            .single();
        return donationFromRow(row);
      } on supabase.PostgrestException catch (error) {
        // No donor profile to link the donation to.
        if (error.code == PostgresCodes.missingLink) {
          throw const DonationException('Only donors can add donations.');
        }
        rethrow;
      }
    });
  }

  /// Empty or spaces-only text is saved as "no value".
  String? _blankToNull(String? text) {
    final trimmed = text?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  /// Runs [action] and turns any database or network error into a
  /// [DonationException] with a message the screens can show.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DonationException {
      rethrow;
    } catch (error) {
      throw DonationException(databaseErrorMessage(error));
    }
  }
}
