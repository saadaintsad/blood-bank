import 'package:bloodbank/app.dart';
import 'package:bloodbank/data/mock/mock_push_notifications.dart';
import 'package:bloodbank/data/mock/sample_users.dart';
import 'package:bloodbank/models/push_message.dart';
import 'package:bloodbank/screens/dashboard/dashboard_screen.dart';
import 'package:bloodbank/screens/requests/request_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/layout_helpers.dart';

/// The whole app with a fake push service: snackbars for pushes that
/// arrive while it is open, and taps that open the right screen.
void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadTestFonts();
  });

  const alert = PushMessage(
    kind: PushKind.newRequest,
    requestId: 'request-1',
    title: 'B+ blood needed',
    body: 'Sample Hospital, Dhaka · 2 units · needed tomorrow',
  );
  const question = PushMessage(
    kind: PushKind.donateQuestion,
    requestId: 'request-3',
    title: 'Did you donate?',
  );

  Future<MockPushNotifications> startApp(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1600);
    addTearDown(tester.view.reset);
    final push = MockPushNotifications();
    await tester.pumpWidget(ReddifyApp(pushNotificationsBuilder: () => push));
    await tester.pumpAndSettle();
    return push;
  }

  Future<void> logInAsSampleDonor(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(TextButton, 'Log in'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '01700000002');
    await tester.enterText(fields.at(1), samplePassword);
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    // Let the login snackbar go, so the push's snackbar is next.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  testWidgets('logging in starts push notifications', (tester) async {
    final push = await startApp(tester);
    await logInAsSampleDonor(tester);

    expect(push.calls, ['start']);
  });

  testWidgets('a push while the app is open shows a snackbar; Open opens '
      'the request', (tester) async {
    final push = await startApp(tester);
    await logInAsSampleDonor(tester);

    push.emitForeground(alert);
    await tester.pumpAndSettle();

    expect(find.textContaining('B+ blood needed'), findsOneWidget);
    await tester.tap(find.widgetWithText(SnackBarAction, 'Open'));
    await tester.pumpAndSettle();

    expect(find.byType(RequestDetailsScreen), findsOneWidget);
  });

  testWidgets('tapping a "Did you donate?" push opens the Dashboard', (
    tester,
  ) async {
    final push = await startApp(tester);
    await logInAsSampleDonor(tester);

    push.emitOpened(question);
    await tester.pumpAndSettle();

    expect(find.byType(DashboardScreen), findsOneWidget);
  });

  testWidgets('pushes are ignored while logged out', (tester) async {
    final push = await startApp(tester);

    push.emitForeground(alert);
    push.emitOpened(alert);
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(RequestDetailsScreen), findsNothing);
  });
}
