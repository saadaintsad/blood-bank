import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../models/donor.dart';
import '../../models/donor_search_filters.dart';
import '../../models/donor_search_result.dart';
import '../../utils/donor_search.dart';
import '../repositories/donor_repository.dart';
import 'database_error_messages.dart';
import 'donor_rows.dart';

/// Donor profiles stored in the Supabase `donor_profiles` table
/// (supabase/migrations/20261201000000_donors.sql).
///
/// Row Level Security lets each user read and change only their own row.
/// Other donors are found through the `search_donors` database function,
/// which returns only the fields everyone may see.
class SupabaseDonorRepository implements DonorRepository {
  SupabaseDonorRepository(this._client, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final supabase.SupabaseClient _client;

  /// Gives the current time, for working out Green or Yellow.
  final DateTime Function() _clock;

  static const String _alreadyDonorMessage =
      'You are already registered as a donor.';

  @override
  Future<DonorProfile> registerDonor(DonorProfile profile) {
    return _guard(() async {
      try {
        // `.select().single()` returns the row as saved, so we show what
        // the database actually stored.
        final row = await _client
            .from('donor_profiles')
            .insert(donorProfileInsertRow(profile))
            .select(donorProfileColumns)
            .single();
        return donorProfileFromRow(row, _clock());
      } on supabase.PostgrestException catch (error) {
        // The user already has a row (user_id is the primary key).
        if (error.code == PostgresCodes.duplicate) {
          throw const DonorException(_alreadyDonorMessage);
        }
        rethrow;
      }
    });
  }

  @override
  Future<DonorProfile?> getProfile(String userId) {
    return _guard(() async {
      final row = await _client
          .from('donor_profiles')
          .select(donorProfileColumns)
          .eq('user_id', userId)
          .maybeSingle(); // null instead of an error when not a donor
      return row == null ? null : donorProfileFromRow(row, _clock());
    });
  }

  @override
  Future<List<DonorSearchResult>> searchDonors(
    DonorSearchFilters filters, {
    required String viewerId,
  }) {
    return _guard(() async {
      // rpc() calls a database function. The function leaves out the
      // viewer itself (it knows who is logged in), so viewerId isn't sent.
      final rows = await _client.rpc<List<dynamic>>(
        'search_donors',
        params: {
          'p_blood_group': filters.bloodGroup,
          'p_district': filters.district,
          'p_name': filters.name.trim(),
          'p_only_available': filters.onlyAvailable,
        },
      );
      final results = [
        for (final row in rows)
          searchResultFromRow(row as Map<String, dynamic>),
      ];
      // The same order as the mock, from one tested function.
      return sortSearchResults(results, preferredArea: filters.area);
    });
  }

  @override
  Future<String?> getDonorPhone(
    String donorId, {
    required String viewerId,
  }) {
    return _guard(() async {
      // The database function decides: the number comes back only while
      // the viewer has a live request this donor can give to and the
      // donor is not Red; otherwise null. The phone column itself can't
      // be read by other users.
      return _client.rpc<String?>(
        'get_donor_phone',
        params: {'p_donor_id': donorId},
      );
    });
  }

  @override
  Future<DonorProfile> setAvailable(String userId, {required bool available}) {
    // Only Red is stored. Switching on lets the date decide Green/Yellow.
    return _update(userId, {'is_available': available});
  }

  @override
  Future<DonorProfile> updateLocation(
    String userId, {
    required String district,
    required String area,
    String? extraLocationDetails,
  }) {
    final extra = extraLocationDetails?.trim() ?? '';
    return _update(userId, {
      'district': district,
      'area': area.trim(),
      // Store "no extra details" as null, not as an empty string.
      'extra_location_details': extra.isEmpty ? null : extra,
    });
  }

  @override
  Future<DonorProfile> setReceiveAlerts(
    String userId, {
    required bool receiveAlerts,
  }) {
    return _update(userId, {'receive_alerts': receiveAlerts});
  }

  /// Changes [values] on [userId]'s own row and returns the saved profile.
  Future<DonorProfile> _update(String userId, Map<String, dynamic> values) {
    return _guard(() async {
      final row = await _client
          .from('donor_profiles')
          .update(values)
          .eq('user_id', userId)
          .select(donorProfileColumns)
          .maybeSingle();
      // No row: not a donor (or not their row, which RLS hides).
      if (row == null) {
        throw const DonorException('You are not registered as a donor.');
      }
      return donorProfileFromRow(row, _clock());
    });
  }

  /// Runs [action] and turns any database or network error into a
  /// [DonorException] with a message the screens can show.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DonorException {
      rethrow; // Already friendly.
    } catch (error) {
      throw DonorException(databaseErrorMessage(error));
    }
  }
}
