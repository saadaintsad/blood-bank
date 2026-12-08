import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../models/hospital.dart';
import '../repositories/hospital_repository.dart';
import 'database_error_messages.dart';
import 'hospital_rows.dart';

/// The hospital list in the Supabase `hospitals` table
/// (supabase/migrations/20261208000000_hospitals.sql). Everyone can read
/// it; nobody can change it from the app.
class SupabaseHospitalRepository implements HospitalRepository {
  SupabaseHospitalRepository(this._client);

  final supabase.SupabaseClient _client;

  @override
  Future<List<Hospital>> getHospitals(String district) async {
    try {
      final rows = await _client
          .from('hospitals')
          .select(hospitalColumns)
          .eq('district', district)
          .order('name', ascending: true);
      return rows.map(hospitalFromRow).toList();
    } catch (error) {
      throw HospitalException(databaseErrorMessage(error));
    }
  }
}
