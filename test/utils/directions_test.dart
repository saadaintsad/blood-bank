import 'package:bloodbank/models/blood_request.dart';
import 'package:bloodbank/utils/directions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  BloodRequest request({
    String hospital = 'Sample Hospital',
    double? latitude,
    double? longitude,
  }) {
    return BloodRequest(
      id: 'request-1',
      ownerId: 'user-3',
      patientName: 'Sample Patient',
      bloodGroup: 'B+',
      unitsNeeded: 1,
      hospital: hospital,
      hospitalLatitude: latitude,
      hospitalLongitude: longitude,
      district: 'Dhaka',
      requiredDate: DateTime(2026, 12, 9),
      createdAt: DateTime(2026, 12, 8),
    );
  }

  test('a listed hospital goes to its exact point', () {
    final uri = directionsUri(request(latitude: 23.7465, longitude: 90.376));

    expect(uri.scheme, 'https');
    expect(uri.host, 'www.google.com');
    expect(uri.path, '/maps/dir/');
    expect(uri.queryParameters, {
      'api': '1',
      'destination': '23.7465,90.376',
    });
  });

  test('a typed-in hospital is searched as "name, district"', () {
    final uri = directionsUri(request(hospital: "St. Mary's & Co Hospital"));

    expect(
      uri.queryParameters['destination'],
      "St. Mary's & Co Hospital, Dhaka",
    );
    // The & is encoded, so it can't start a new parameter.
    expect(uri.query, isNot(contains('& Co')));
    expect(uri.queryParameters.keys, ['api', 'destination']);
  });

  test('only one coordinate is treated as no point', () {
    final uri = directionsUri(request(latitude: 23.7));
    expect(uri.queryParameters['destination'], 'Sample Hospital, Dhaka');
  });
}
