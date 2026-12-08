import 'package:bloodbank/data/supabase/hospital_rows.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads every field', () {
    final hospital = hospitalFromRow({
      'id': '3f2a7c1e-0000-4000-8000-000000000001',
      'name': "Sample Children's Hospital",
      'area': 'Mohammadpur',
      'district': 'Dhaka',
      'latitude': 23.7662,
      'longitude': 90.3589,
    });

    expect(hospital.id, '3f2a7c1e-0000-4000-8000-000000000001');
    expect(hospital.name, "Sample Children's Hospital");
    expect(hospital.area, 'Mohammadpur');
    expect(hospital.district, 'Dhaka');
    expect(hospital.latitude, 23.7662);
    expect(hospital.longitude, 90.3589);
    expect(hospital.label, "Sample Children's Hospital · Mohammadpur");
  });

  test('whole-number coordinates and a missing area are fine', () {
    final hospital = hospitalFromRow({
      'id': 'h-1',
      'name': 'Sample Hospital',
      'area': null,
      'district': 'Dhaka',
      'latitude': 24,
      'longitude': 90,
    });

    expect(hospital.latitude, 24.0);
    expect(hospital.longitude, 90.0);
    expect(hospital.area, isNull);
    expect(hospital.label, 'Sample Hospital');
  });
}
