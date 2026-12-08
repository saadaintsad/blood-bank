import 'package:bloodbank/data/mock/mock_hospital_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MockHospitalRepository repository;

  setUp(() {
    repository = MockHospitalRepository(
      MockStore(today: DateTime(2026, 12, 8)),
      delay: Duration.zero,
    );
  });

  test("a district's hospitals, sorted by name", () async {
    final hospitals = await repository.getHospitals('Dhaka');

    expect(hospitals.map((h) => h.name), [
      "Sample Children's Hospital",
      'Sample General Hospital',
      'Sample Hospital',
      'Sample Medical College Hospital',
      'Sample Specialised Hospital',
    ]);
    expect(hospitals.every((h) => h.district == 'Dhaka'), isTrue);
  });

  test('a district without sample hospitals gets an empty list', () async {
    expect(await repository.getHospitals('Khulna'), isEmpty);
  });
}
