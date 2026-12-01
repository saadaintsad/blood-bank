import 'package:bloodbank/models/push_message.dart';
import 'package:bloodbank/utils/push_routing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PushDestination destinationOf(PushKind kind) =>
      destinationFor(PushMessage(kind: kind, requestId: 'request-1'));

  test('request alerts and plain closed pushes open the request', () {
    expect(destinationOf(PushKind.newRequest), PushDestination.requestDetails);
    expect(destinationOf(PushKind.emergency), PushDestination.requestDetails);
    expect(
      destinationOf(PushKind.requestClosed),
      PushDestination.requestDetails,
    );
  });

  test('"Did you donate?" pushes open the Dashboard', () {
    expect(destinationOf(PushKind.closedAsk), PushDestination.dashboard);
    expect(destinationOf(PushKind.donateQuestion), PushDestination.dashboard);
    expect(destinationOf(PushKind.donateReminder), PushDestination.dashboard);
  });
}
