import 'package:bloodbank/data/supabase/interest_rows.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// A donor_responses row as Supabase returns it.
  Map<String, dynamic> responseRow({
    String? endedEarlyAt,
    String? answeredAt,
    bool? donated,
  }) => {
    'id': 'b1c2d3e4-0000-4000-8000-000000000001',
    'request_id': '0f8fad5b-d9cb-469f-a165-70867728950e',
    'donor_id': 'donor-1',
    'tapped_at': '2026-11-30T04:15:00+00:00',
    'ask_donated_at': '2026-12-01T14:00:00+00:00',
    'ended_early_at': endedEarlyAt,
    'answered_at': answeredAt,
    'donated': donated,
  };

  /// The blood_requests row PostgREST embeds under the response.
  final Map<String, dynamic> requestRow = {
    'id': '0f8fad5b-d9cb-469f-a165-70867728950e',
    'owner_id': 'owner-1',
    'patient_name': 'Sample Patient',
    'blood_group': 'B+',
    'units_needed': 2,
    'hospital': 'Sample Hospital',
    'district': 'Dhaka',
    'required_date': '2026-12-01',
    'notes': null,
    'status': 'fulfilled',
    'created_at': '2026-11-30T03:00:00+00:00',
  };

  group('response row', () {
    test('reads an unanswered response, times in local time', () {
      final response = responseFromRow(responseRow());
      expect(response.id, 'b1c2d3e4-0000-4000-8000-000000000001');
      expect(response.requestId, '0f8fad5b-d9cb-469f-a165-70867728950e');
      expect(response.donorId, 'donor-1');
      expect(response.tappedAt, DateTime.utc(2026, 11, 30, 4, 15).toLocal());
      // 14:00 UTC is 8 PM in Dhaka.
      expect(response.askDonatedAt, DateTime.utc(2026, 12, 1, 14).toLocal());
      expect(response.endedEarlyAt, isNull);
      expect(response.answeredAt, isNull);
      expect(response.donated, isNull);
      expect(response.isAnswered, isFalse);
    });

    test('reads an answer', () {
      final response = responseFromRow(
        responseRow(answeredAt: '2026-12-01T15:00:00+00:00', donated: true),
      );
      expect(response.answeredAt, DateTime.utc(2026, 12, 1, 15).toLocal());
      expect(response.donated, isTrue);
      expect(response.isAnswered, isTrue);
    });

    test('reads a cancel', () {
      final response = responseFromRow(
        responseRow(endedEarlyAt: '2026-11-30T05:00:00+00:00'),
      );
      expect(response.endedEarlyAt, DateTime.utc(2026, 11, 30, 5).toLocal());
    });
  });

  test('a question row carries its embedded request', () {
    final question = donateQuestionFromRow({
      ...responseRow(),
      'blood_requests': requestRow,
    });
    expect(question.response.donorId, 'donor-1');
    expect(question.request.id, question.response.requestId);
    expect(question.request.hospital, 'Sample Hospital');
    expect(question.request.status, RequestStatus.fulfilled);
    expect(question.request.requiredDate, DateTime(2026, 12, 1));
  });

  test('an interested-donor row', () {
    final donor = interestedDonorFromRow({
      'donor_id': 'donor-1',
      'name': 'Sample Donor',
      'blood_group': 'O+',
      'area': 'Mirpur',
      'phone': '01700000002',
      'tapped_at': '2026-11-30T04:15:00+00:00',
    });
    expect(donor.donorId, 'donor-1');
    expect(donor.name, 'Sample Donor');
    expect(donor.bloodGroup, 'O+');
    expect(donor.area, 'Mirpur');
    expect(donor.phone, '01700000002');
    expect(donor.tappedAt, DateTime.utc(2026, 11, 30, 4, 15).toLocal());
  });

  test('the question columns embed the request without its phone', () {
    expect(responseWithRequestColumns, contains('blood_requests('));
    expect(responseWithRequestColumns, isNot(contains('contact_phone')));
  });
}
