import 'package:bloodbank/data/mock/mock_auth_repository.dart';
import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/data/mock/sample_users.dart';
import 'package:bloodbank/providers/auth_provider.dart';
import 'package:bloodbank/screens/profile/change_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../helpers/layout_helpers.dart';

/// Change password after a failed attempt: every field must stay editable.
void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadTestFonts();
  });

  /// Shows Change password for a logged-in Sample Seeker.
  Future<void> openScreen(WidgetTester tester) async {
    final store = MockStore();
    final auth = AuthProvider(
      MockAuthRepository(store, delay: Duration.zero),
      MockDonorRepository(store, delay: Duration.zero),
    );
    // Real async work (the mock's Future.delayed) runs in runAsync.
    await tester.runAsync(
      () => auth.logIn(phone: '01700000001', password: samplePassword),
    );
    await pumpAt(
      tester,
      390,
      ChangeNotifierProvider.value(
        value: auth,
        child: const ChangePasswordScreen(),
      ),
    );
  }

  /// The text field under the label [label].
  Finder field(String label) => find
      .descendant(
        of: find.ancestor(of: find.text(label), matching: find.byType(Column)),
        matching: find.byType(EditableText),
      )
      .first;

  String textOf(WidgetTester tester, String label) =>
      tester.widget<EditableText>(field(label)).controller.text;

  testWidgets('New password can be edited after a wrong current password', (
    tester,
  ) async {
    await openScreen(tester);

    await tester.enterText(field('Current password'), 'wrong-pass1');
    await tester.enterText(field('New password'), 'newpass123');
    await tester.enterText(field('Confirm new password'), 'newpass123');
    await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
    await tester.pumpAndSettle();
    expect(find.text('Current password is wrong.'), findsOneWidget);

    // Fix the current password, then go back to New password.
    await tester.enterText(field('Current password'), samplePassword);
    await tester.tap(field('New password'));
    await tester.pump();

    // Backspace deletes the last character...
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(textOf(tester, 'New password'), 'newpass12');

    // ...and typing replaces the text.
    await tester.enterText(field('New password'), 'better456');
    await tester.pump();
    expect(textOf(tester, 'New password'), 'better456');
    expect(textOf(tester, 'Confirm new password'), 'newpass123');

    // Let the snackbar's timer run out before the test ends.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  // The bug itself only shows in Chrome: Flutter web uses each autofill
  // hint as the id of a hidden <input>, and two fields with the same hint
  // locked New password after a failed attempt. Widget tests don't run
  // that browser code, so this guards the cause instead.
  testWidgets('no two fields share an autofill hint', (tester) async {
    await openScreen(tester);

    final hints = [
      for (final editable in tester.widgetList<EditableText>(
        find.byType(EditableText),
      ))
        ...?editable.autofillHints,
    ];

    expect(hints, unorderedEquals(['password', 'newPassword']));
    expect(hints.toSet().length, hints.length);
  });
}
