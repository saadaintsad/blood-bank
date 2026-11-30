import 'package:bloodbank/utils/constants.dart';
import 'package:bloodbank/utils/field_limits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // District is picked from a list, never typed, so the form can't limit
  // it. Instead check that every name fits the database column.
  test('every district name fits the database limit', () {
    for (final district in bangladeshDistricts) {
      expect(district.length, lessThanOrEqualTo(maxDistrictLength));
    }
  });
}
