import '../../models/hospital.dart';

/// What the app needs from the hospital list.
///
/// MockHospitalRepository serves a few sample hospitals (mock mode and
/// tests); SupabaseHospitalRepository reads the `hospitals` table, which
/// only the Supabase Dashboard can change.
abstract class HospitalRepository {
  /// The hospitals in [district], sorted by name. Empty when the list has
  /// none there (Post Request then asks for the name as text).
  ///
  /// Throws [HospitalException] if the list can't be loaded.
  Future<List<Hospital>> getHospitals(String district);
}

/// A problem loading the hospital list, with a message for the user.
class HospitalException implements Exception {
  const HospitalException(this.message);

  final String message;

  @override
  String toString() => message;
}
