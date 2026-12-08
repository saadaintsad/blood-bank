import 'package:bloodbank/data/supabase/request_rows.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:bloodbank/models/new_blood_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// A blood_requests row as Supabase returns it (no contact_phone).
  Map<String, dynamic> row({
    String status = 'open',
    String? notes,
    String? hospitalId,
    Map<String, dynamic>? hospitals,
  }) => {
    'id': '0f8fad5b-d9cb-469f-a165-70867728950e',
    'owner_id': 'owner-1',
    'patient_name': 'Sample Patient',
    'blood_group': 'B+',
    'units_needed': 2,
    'hospital': 'Sample Hospital',
    'hospital_id': hospitalId,
    'hospitals': hospitals,
    'district': 'Dhaka',
    'required_date': '2026-12-03',
    'notes': notes,
    'status': status,
    'created_at': '2026-11-30T04:15:00+00:00',
  };

  group('request row', () {
    test('reads every field, without the contact phone', () {
      final request = requestFromRow(row(notes: 'Come by noon'));
      expect(request.id, '0f8fad5b-d9cb-469f-a165-70867728950e');
      expect(request.ownerId, 'owner-1');
      expect(request.patientName, 'Sample Patient');
      expect(request.bloodGroup, 'B+');
      expect(request.unitsNeeded, 2);
      expect(request.hospital, 'Sample Hospital');
      expect(request.district, 'Dhaka');
      expect(request.requiredDate, DateTime(2026, 12, 3));
      expect(request.notes, 'Come by noon');
      expect(request.status, RequestStatus.open);
      expect(request.contactPhone, isNull);
      // The same moment, shown in local time.
      expect(request.createdAt, DateTime.utc(2026, 11, 30, 4, 15).toLocal());
    });

    test('a typed-in hospital has no id and no point', () {
      final request = requestFromRow(row());
      expect(request.hospitalId, isNull);
      expect(request.hospitalLatitude, isNull);
      expect(request.hospitalLongitude, isNull);
    });

    test('a listed hospital brings its id and point', () {
      final request = requestFromRow(
        row(
          hospitalId: 'a1b2c3d4-0000-4000-8000-000000000001',
          hospitals: {'latitude': 23.7465, 'longitude': 90},
        ),
      );
      expect(request.hospitalId, 'a1b2c3d4-0000-4000-8000-000000000001');
      expect(request.hospitalLatitude, 23.7465);
      expect(request.hospitalLongitude, 90.0);
    });

    test('reads each stored status', () {
      expect(
        requestFromRow(row(status: 'fulfilled')).status,
        RequestStatus.fulfilled,
      );
      expect(
        requestFromRow(row(status: 'cancelled')).status,
        RequestStatus.cancelled,
      );
      expect(
        () => requestFromRow(row(status: 'expired')),
        throwsFormatException,
      );
    });
  });

  group('status text', () {
    test('matches the database values', () {
      expect(requestStatusToSql(RequestStatus.open), 'open');
      expect(requestStatusToSql(RequestStatus.fulfilled), 'fulfilled');
      expect(requestStatusToSql(RequestStatus.cancelled), 'cancelled');
    });

    test('Expired is never saved', () {
      expect(
        () => requestStatusToSql(RequestStatus.expired),
        throwsArgumentError,
      );
    });
  });

  group('insert row', () {
    NewBloodRequest draft({String? notes, String? hospitalId}) =>
        NewBloodRequest(
      ownerId: 'owner-1',
      patientName: '  Sample Patient ',
      bloodGroup: 'O-',
      unitsNeeded: 1,
      hospital: 'Sample Hospital ',
      district: 'Sylhet',
      requiredDate: DateTime(2026, 12, 1, 15, 30),
      contactPhone: '01700000001',
      notes: notes,
      hospitalId: hospitalId,
    );

    test('sends the form fields, trimmed, with a plain date', () {
      final insert = requestInsertRow(draft(notes: ' Surgery at 2 PM '));
      expect(insert, {
        'owner_id': 'owner-1',
        'patient_name': 'Sample Patient',
        'blood_group': 'O-',
        'units_needed': 1,
        'hospital': 'Sample Hospital',
        'hospital_id': null,
        'district': 'Sylhet',
        'required_date': '2026-12-01',
        'contact_phone': '01700000001',
        'notes': 'Surgery at 2 PM',
      });
    });

    test('a picked hospital sends its id', () {
      final insert = requestInsertRow(draft(hospitalId: 'hospital-uuid'));
      expect(insert['hospital_id'], 'hospital-uuid');
    });

    test('empty notes are sent as null', () {
      expect(requestInsertRow(draft(notes: '   '))['notes'], isNull);
      expect(requestInsertRow(draft())['notes'], isNull);
    });
  });

  test('isUuid tells database ids from mock ids', () {
    expect(isUuid('0f8fad5b-d9cb-469f-a165-70867728950e'), isTrue);
    expect(isUuid('request-1'), isFalse);
  });
}
