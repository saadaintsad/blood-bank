import 'package:bloodbank/models/push_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads every kind the server sends', () {
    // The same names as push_events.kind in the push migration.
    const names = {
      'new_request': PushKind.newRequest,
      'emergency': PushKind.emergency,
      'request_closed': PushKind.requestClosed,
      'closed_ask': PushKind.closedAsk,
      'donate_question': PushKind.donateQuestion,
      'donate_reminder': PushKind.donateReminder,
    };
    names.forEach((name, kind) {
      final message = PushMessage.fromData({
        'type': name,
        'request_id': 'request-1',
      });
      expect(message?.kind, kind, reason: name);
      expect(message?.requestId, 'request-1');
    });
  });

  test('keeps the title and body', () {
    final message = PushMessage.fromData(
      {'type': 'emergency', 'request_id': 'request-1'},
      title: 'Emergency: B+ blood needed',
      body: 'Can you help or share?',
    );

    expect(message?.title, 'Emergency: B+ blood needed');
    expect(message?.body, 'Can you help or share?');
  });

  test('ignores a kind this app does not know', () {
    expect(
      PushMessage.fromData({'type': 'something_new', 'request_id': 'r'}),
      isNull,
    );
  });

  test('ignores a push without a request id', () {
    expect(PushMessage.fromData({'type': 'new_request'}), isNull);
    expect(
      PushMessage.fromData({'type': 'new_request', 'request_id': ''}),
      isNull,
    );
    expect(PushMessage.fromData(const {}), isNull);
  });
}
