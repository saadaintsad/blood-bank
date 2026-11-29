import 'package:bloodbank/data/mock/mock_auth_repository.dart';
import 'package:bloodbank/data/mock/mock_donation_repository.dart';
import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_interest_repository.dart';
import 'package:bloodbank/data/mock/mock_request_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/data/mock/sample_users.dart';
import 'package:bloodbank/data/repositories/donation_repository.dart';
import 'package:bloodbank/data/repositories/donor_repository.dart';
import 'package:bloodbank/data/repositories/interest_repository.dart';
import 'package:bloodbank/data/repositories/request_repository.dart';
import 'package:bloodbank/providers/auth_provider.dart';
import 'package:bloodbank/providers/main_tab_provider.dart';
import 'package:bloodbank/screens/home/root_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../helpers/layout_helpers.dart';

/// Layout checks for the bottom navigation and each tab at 360 dp and
/// 390 dp (see test/screens/requests/requests_layout_test.dart for how
/// they work).
void main() {
  const widths = [360.0, 390.0];
  final today = DateTime(2026, 11, 28);
  final now = DateTime(2026, 11, 28, 10);

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadTestFonts();
  });

  /// The root screen with every app-wide provider, as in app.dart. Logs
  /// in with [phone] first, unless it is null.
  Future<Widget> root(WidgetTester tester, {String? phone}) async {
    final store = MockStore(today: today, now: now);
    final donors = MockDonorRepository(store, delay: Duration.zero);
    final auth = AuthProvider(
      MockAuthRepository(store, delay: Duration.zero),
      donors,
      clock: () => store.now,
    );
    if (phone != null) {
      await tester.runAsync(
        () => auth.logIn(phone: phone, password: samplePassword),
      );
    }
    return MultiProvider(
      providers: [
        Provider<DonorRepository>.value(value: donors),
        Provider<RequestRepository>.value(
          value: MockRequestRepository(store, delay: Duration.zero),
        ),
        Provider<InterestRepository>.value(
          value: MockInterestRepository(store, delay: Duration.zero),
        ),
        Provider<DonationRepository>.value(
          value: MockDonationRepository(store, delay: Duration.zero),
        ),
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(create: (_) => MainTabProvider()),
      ],
      child: const RootScreen(),
    );
  }

  /// Taps the bottom-bar destination with [label].
  Future<void> tapTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('logged-out users see Home without the bar', (tester) async {
    await pumpAt(tester, 360, await root(tester));

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Register as Donor'), findsOneWidget);
    expect(find.byTooltip('Log out'), findsNothing);
  });

  for (final width in widths) {
    final label = width.toInt();

    testWidgets('donor Home tab fits at $label dp', (tester) async {
      await pumpAt(tester, width, await root(tester, phone: '01700000002'));

      expect(find.byType(NavigationBar), findsOneWidget);
      // The temporary app-bar icons (Dashboard, Log out) are gone.
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(IconButton),
        ),
        findsNothing,
      );
      await capture(tester, 'shell_home_$label');
    });

    testWidgets('Find Blood tab fits at $label dp', (tester) async {
      await pumpAt(tester, width, await root(tester, phone: '01700000003'));
      await tapTab(tester, 'Find Blood');

      expect(
        find.text('Filled in from your request: B+ in Dhaka.'),
        findsOneWidget,
      );
      // A tab, so no back arrow.
      expect(find.byType(BackButton), findsNothing);
      await capture(tester, 'shell_find_blood_$label');
    });

    testWidgets('donor Requests tab fits at $label dp', (tester) async {
      await pumpAt(tester, width, await root(tester, phone: '01700000002'));
      await tapTab(tester, 'Requests');

      expect(find.text('My Requests'), findsOneWidget);
      expect(find.text('Open in Dhaka'), findsOneWidget);
      await capture(tester, 'shell_requests_mine_$label');

      await tester.tap(find.text('Open in Dhaka'));
      await tester.pumpAndSettle();
      expect(find.text('Requests in Dhaka'), findsOneWidget);
      await capture(tester, 'shell_requests_open_$label');
    });

    testWidgets('seeker Requests tab has no sub-tabs at $label dp', (
      tester,
    ) async {
      await pumpAt(tester, width, await root(tester, phone: '01700000003'));
      await tapTab(tester, 'Requests');

      expect(find.byType(TabBar), findsNothing);
      expect(find.text('My Requests'), findsOneWidget);
      await capture(tester, 'shell_requests_seeker_$label');
    });

    testWidgets('Dashboard tab fits at $label dp', (tester) async {
      await pumpAt(tester, width, await root(tester, phone: '01700000002'));
      await tapTab(tester, 'Dashboard');

      expect(find.text('View profile and settings'), findsOneWidget);
      expect(find.byTooltip('Settings'), findsOneWidget);
      await capture(tester, 'shell_dashboard_$label');
    });
  }

  testWidgets('the Open Requests tile opens Requests on Open', (tester) async {
    await pumpAt(tester, 390, await root(tester, phone: '01700000002'));
    await tapTab(tester, 'Dashboard');
    await tester.scrollUntilVisible(find.text('Open Requests in Dhaka'), 200);
    await tester.tap(find.text('Open Requests in Dhaka'));
    await tester.pumpAndSettle();

    expect(find.text('Requests in Dhaka'), findsOneWidget);
  });
}
