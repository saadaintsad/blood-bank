import 'package:bloodbank/app.dart';
import 'package:bloodbank/data/mock/sample_users.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../helpers/layout_helpers.dart';

/// Drives the whole app (ReddifyApp, with its real routes and the mock
/// repositories' 600 ms delays) through Profile, Settings and log out.
/// pumpAndSettle moves the test's fake clock past those delays.
void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadTestFonts();
  });

  Future<void> startApp(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ReddifyApp());
    await tester.pumpAndSettle();
  }

  /// Moves the fake clock past a snackbar's 4 seconds, so the next one
  /// shows instead of waiting in the queue. It also lets any late reload
  /// (e.g. the Dashboard's after Log out) finish before the test ends.
  Future<void> letSnackBarsGo(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  Future<void> logIn(WidgetTester tester, String phone, String password) async {
    await tester.tap(find.widgetWithText(TextButton, 'Log in'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), phone);
    await tester.enterText(fields.at(1), password);
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    await letSnackBarsGo(tester);
  }

  Future<void> tapTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSettings(WidgetTester tester) async {
    await tapTab(tester, 'Dashboard');
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  testWidgets('log in shows the tabs; Log out goes back to Home', (
    tester,
  ) async {
    await startApp(tester);
    expect(find.byType(NavigationBar), findsNothing);

    await logIn(tester, '01700000002', samplePassword);
    expect(find.byType(NavigationBar), findsOneWidget);

    await openSettings(tester);
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Register as Donor'), findsOneWidget);
    await letSnackBarsGo(tester);
  });

  testWidgets('a name saved in Edit profile shows on Profile and the '
      'Dashboard', (tester) async {
    await startApp(tester);
    await logIn(tester, '01700000001', samplePassword);

    await tapTab(tester, 'Dashboard');
    await tester.tap(find.text('View profile and settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Rahim Uddin');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    // Back on Profile, which shows the new name in the header and row.
    expect(find.text('Profile updated.'), findsOneWidget);
    expect(find.text('Rahim Uddin'), findsNWidgets(2));

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Rahim Uddin'), findsOneWidget); // Dashboard card.
    await letSnackBarsGo(tester);
  });

  testWidgets('after Change password only the new password logs in', (
    tester,
  ) async {
    await startApp(tester);
    await logIn(tester, '01700000001', samplePassword);
    await openSettings(tester);
    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), samplePassword);
    await tester.enterText(fields.at(1), 'newpass123');
    await tester.enterText(fields.at(2), 'newpass123');
    await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Password changed'), findsOneWidget);

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();

    await logIn(tester, '01700000001', samplePassword);
    expect(find.byType(NavigationBar), findsNothing); // Old one fails.

    final fields2 = find.byType(TextFormField);
    await tester.enterText(fields2.at(1), 'newpass123');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    await letSnackBarsGo(tester);
  });
}
