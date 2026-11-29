import 'package:bloodbank/data/mock/mock_auth_repository.dart';
import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/data/mock/sample_users.dart';
import 'package:bloodbank/providers/auth_provider.dart';
import 'package:bloodbank/screens/home/widgets/home_actions.dart';
import 'package:bloodbank/screens/home/widgets/home_donor_card.dart';
import 'package:bloodbank/widgets/home_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../helpers/layout_helpers.dart';

/// Home's hero card must match who is looking: an example when logged
/// out, "not a donor yet" for seekers, and the donor's own card for
/// donors.
void main() {
  const widths = [360.0, 390.0];
  final today = DateTime(2026, 11, 28);

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadTestFonts();
  });

  /// An AuthProvider on a fresh store, logged in as [phone] (or logged
  /// out when null). [prepare] can change the store first.
  Future<AuthProvider> authFor(
    WidgetTester tester, {
    String? phone,
    Future<void> Function(MockStore store)? prepare,
  }) async {
    final store = MockStore(today: today);
    final auth = AuthProvider(
      MockAuthRepository(store, delay: Duration.zero),
      MockDonorRepository(store, delay: Duration.zero),
      clock: () => today,
    );
    // runAsync: real async work (the mock's Future.delayed) inside a
    // widget test, which otherwise runs on a fake clock.
    await tester.runAsync(() async {
      await prepare?.call(store);
      if (phone != null) {
        await auth.logIn(phone: phone, password: samplePassword);
      }
    });
    return auth;
  }

  /// Home's hero with the real card and buttons, as Home shows it.
  Widget heroWith(AuthProvider auth) {
    return ChangeNotifierProvider.value(
      value: auth,
      child: const Scaffold(
        body: SingleChildScrollView(
          child: HomeHero(card: HomeDonorCard(), actions: HomeActions()),
        ),
      ),
    );
  }

  for (final width in widths) {
    final label = width.toInt();

    testWidgets('logged out: an example card at $label dp', (tester) async {
      final auth = await authFor(tester);
      await pumpAt(tester, width, heroWith(auth));

      expect(find.text('Example donor card'), findsOneWidget);
      expect(find.text('Example'), findsOneWidget);
      // No real status for a card that belongs to nobody.
      expect(find.text('Available to donate'), findsNothing);
      expect(find.text('Available'), findsNothing);
      await capture(tester, 'home_card_example_$label');
    });

    testWidgets('seeker: not a donor yet at $label dp', (tester) async {
      final auth = await authFor(tester, phone: '01700000001');
      await pumpAt(tester, width, heroWith(auth));

      expect(find.text("You're not a donor yet"), findsOneWidget);
      expect(
        find.text('Register below to appear in donor searches.'),
        findsOneWidget,
      );
      // Only one way to register: the outlined button, not a card link.
      expect(
        find.widgetWithText(TextButton, 'Register as Donor'),
        findsNothing,
      );
      expect(
        find.widgetWithText(OutlinedButton, 'Register as Donor'),
        findsOneWidget,
      );
      expect(find.text('O−'), findsNothing); // No made-up stamp.
      expect(find.text('Available'), findsNothing);
      await capture(tester, 'home_card_seeker_$label');
    });

    testWidgets('Green donor: their own card at $label dp', (tester) async {
      // Sample Donor is O+ in Badda and has never donated.
      final auth = await authFor(tester, phone: '01700000002');
      await pumpAt(tester, width, heroWith(auth));

      expect(find.text('Your donor card'), findsOneWidget);
      expect(find.text('O+'), findsOneWidget);
      expect(find.text('Badda, Dhaka'), findsOneWidget);
      expect(find.text('Available'), findsOneWidget);
      await capture(tester, 'home_card_donor_$label');
    });
  }

  testWidgets('Yellow donor shows the days left', (tester) async {
    // Tanvir (B+, male) gave 40 days ago: 44 days to go.
    final auth = await authFor(tester, phone: '01700000102');
    await pumpAt(tester, 360, heroWith(auth));

    expect(find.text('B+'), findsOneWidget);
    expect(find.text('Available in 44 days'), findsOneWidget);
  });

  testWidgets('Red donor shows Not available', (tester) async {
    final auth = await authFor(
      tester,
      phone: '01700000002',
      prepare: (store) => MockDonorRepository(
        store,
        delay: Duration.zero,
      ).setAvailable('user-2', available: false),
    );
    await pumpAt(tester, 360, heroWith(auth));

    expect(find.text('Not available'), findsOneWidget);
  });

  testWidgets('the card switches when the user logs out', (tester) async {
    final auth = await authFor(tester, phone: '01700000002');
    await pumpAt(tester, 360, heroWith(auth));
    expect(find.text('Your donor card'), findsOneWidget);

    auth.logOut();
    await tester.pumpAndSettle();

    expect(find.text('Example donor card'), findsOneWidget);
  });
}
