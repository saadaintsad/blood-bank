import '../../models/hospital.dart';
import '../repositories/hospital_repository.dart';
import 'mock_store.dart';

/// Serves the sample hospitals kept in a [MockStore]. No network calls.
class MockHospitalRepository implements HospitalRepository {
  MockHospitalRepository(
    this._store, {
    this.delay = const Duration(milliseconds: 300),
  });

  final MockStore _store;

  /// Pretend server delay. Tests pass Duration.zero.
  final Duration delay;

  @override
  Future<List<Hospital>> getHospitals(String district) async {
    await Future.delayed(delay);
    final hospitals = _store.hospitalsById.values
        .where((hospital) => hospital.district == district)
        .toList();
    // Sorted by name, like the Supabase query.
    hospitals.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return hospitals;
  }
}
