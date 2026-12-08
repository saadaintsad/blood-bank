import 'package:bloodbank/app.dart';
import 'package:bloodbank/data/mock/mock_auth_repository.dart';
import 'package:bloodbank/data/mock/mock_donation_repository.dart';
import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_hospital_repository.dart';
import 'package:bloodbank/data/mock/mock_interest_repository.dart';
import 'package:bloodbank/data/mock/mock_request_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/data/mock/sample_users.dart';
import 'package:bloodbank/data/repositories/donation_repository.dart';
import 'package:bloodbank/data/repositories/donor_repository.dart';
import 'package:bloodbank/data/repositories/hospital_repository.dart';
import 'package:bloodbank/data/repositories/interest_repository.dart';
import 'package:bloodbank/data/repositories/request_repository.dart';
import 'package:bloodbank/providers/auth_provider.dart';
import 'package:bloodbank/providers/main_tab_provider.dart';
import 'package:bloodbank/theme/app_theme.dart';
import 'package:bloodbank/utils/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../helpers/layout_helpers.dart';

/// Every screen at the smallest supported width (360 dp) with the system
/// font size at 130 %, as a user with larger text would see it.
///
/// Flutter reports a "RenderFlex overflowed" error for any widget that
/// doesn't fit, and that error fails the test, so most tests only need
/// to open a screen and check it is the right one.
void main() {
  const width = 360.0;
  const textScale = 1.3;
  // The real date, not a fixed one: this test opens screens through the
  // real routes, whose providers read the real clock (DateTime.now). With
  // a fixed past date, sample requests would show as expired.
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  const seekerPhone = '01700000001';
  const donorPhone = '01700000002';
  const requesterPhone = '01700000003';

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadTestFonts();
  });

  /// Pumps the app with the real routes and mock repositories that answer
  /// straight away, logged in with [phone] (or logged out when null).
  /// Returns the navigator, so tests can open any route.
  Future<NavigatorState> pumpApp(WidgetTester tester, {String? phone}) async {
    // A tall view, so every list item is built and checked at once.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(width, 2400);
    // The test stand-in for the phone's "Font size" setting.
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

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

    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<DonorRepository>.value(value: donors),
          Provider<RequestRepository>.value(
            value: MockRequestRepository(store, delay: Duration.zero),
          ),
          Provider<InterestRepository>.value(
            value: MockInterestRepository(store, delay: Duration.zero),
          ),
          Provider<HospitalRepository>.value(
            value: MockHospitalRepository(store, delay: Duration.zero),
          ),
          Provider<DonationRepository>.value(
            value: MockDonationRepository(store, delay: Duration.zero),
          ),
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(create: (_) => MainTabProvider()),
        ],
        child: MaterialApp(
          navigatorKey: navigatorKey,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          routes: appRoutes,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return navigatorKey.currentState!;
  }

  /// Pushes [route] and waits until it has finished loading.
  Future<void> open(
    WidgetTester tester,
    NavigatorState navigator,
    String route, {
    Object? arguments,
  }) async {
    navigator.pushNamed(route, arguments: arguments);
    await tester.pumpAndSettle();
  }

  /// Taps the bottom navigation destination called [label].
  Future<void> tapTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('logged out', () {
    testWidgets('Home', (tester) async {
      await pumpApp(tester);
      expect(find.text('Register as Donor'), findsOneWidget);
    });

    testWidgets('Login and Sign up', (tester) async {
      final navigator = await pumpApp(tester);
      await open(tester, navigator, AppRoutes.login);
      expect(find.text('Welcome back'), findsOneWidget);

      await open(tester, navigator, AppRoutes.seekerSignup);
      expect(find.text('Create an account'), findsOneWidget);
    });

    testWidgets('Register as Donor, first step', (tester) async {
      final navigator = await pumpApp(tester);
      await open(tester, navigator, AppRoutes.donorRegistration);
      expect(find.textContaining('Your account'), findsWidgets);
    });
  });

  group('seeker (not a donor)', () {
    testWidgets('Dashboard shows Become a Donor', (tester) async {
      await pumpApp(tester, phone: seekerPhone);
      await tapTab(tester, 'Dashboard');
      expect(find.text('Become a Donor'), findsOneWidget);
    });

    testWidgets('Requests tab', (tester) async {
      await pumpApp(tester, phone: seekerPhone);
      await tapTab(tester, 'Requests');
      expect(find.text('My Requests'), findsWidgets);
    });

    testWidgets('Register as Donor starts at About you', (tester) async {
      final navigator = await pumpApp(tester, phone: seekerPhone);
      await open(tester, navigator, AppRoutes.donorRegistration);
      expect(find.text('Registering as'), findsOneWidget);
    });

    testWidgets('Post Request', (tester) async {
      final navigator = await pumpApp(tester, phone: seekerPhone);
      await open(tester, navigator, AppRoutes.postRequest);
      expect(find.text('Patient name'), findsOneWidget);
    });

    testWidgets('Settings for a non-donor', (tester) async {
      final navigator = await pumpApp(tester, phone: seekerPhone);
      await open(tester, navigator, AppRoutes.settings);
      expect(find.text('Change password'), findsOneWidget);
    });
  });

  group('donor', () {
    testWidgets('Home tab', (tester) async {
      await pumpApp(tester, phone: donorPhone);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('Find Blood with results', (tester) async {
      await pumpApp(tester, phone: donorPhone);
      await tapTab(tester, 'Find Blood');
      await tester.tap(find.text('B+').first);
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Search'));
      await tester.pumpAndSettle();
      expect(find.textContaining('found'), findsOneWidget);
    });

    testWidgets('Requests tab, both tabs', (tester) async {
      await pumpApp(tester, phone: donorPhone);
      await tapTab(tester, 'Requests');
      expect(find.text('Open Requests'), findsOneWidget);

      await tester.tap(find.text('Open Requests'));
      await tester.pumpAndSettle();
      expect(find.text('You can give'), findsOneWidget);
    });

    testWidgets('Dashboard', (tester) async {
      await pumpApp(tester, phone: donorPhone);
      await tapTab(tester, 'Dashboard');
      expect(find.text('Did you successfully donate blood?'), findsOneWidget);
      expect(find.text('Add donation'), findsOneWidget);
    });

    testWidgets('Request details, donor view', (tester) async {
      final navigator = await pumpApp(tester, phone: donorPhone);
      await open(
        tester,
        navigator,
        AppRoutes.requestDetails,
        arguments: 'request-1',
      );
      expect(find.text("I'm Interested"), findsOneWidget);
    });

    testWidgets('Request details, not found', (tester) async {
      final navigator = await pumpApp(tester, phone: donorPhone);
      await open(
        tester,
        navigator,
        AppRoutes.requestDetails,
        arguments: 'request-404',
      );
      expect(find.text('This request could not be found.'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
    });

    testWidgets('Donation history and Add donation', (tester) async {
      final navigator = await pumpApp(tester, phone: donorPhone);
      await open(tester, navigator, AppRoutes.donationHistory);
      expect(find.text('Donation history'), findsOneWidget);

      await open(tester, navigator, AppRoutes.addDonation);
      expect(find.text('Save donation'), findsOneWidget);
    });

    testWidgets('Profile, Edit profile, Settings, Change password', (
      tester,
    ) async {
      final navigator = await pumpApp(tester, phone: donorPhone);
      await open(tester, navigator, AppRoutes.profile);
      expect(find.text('Donor details'), findsOneWidget);

      await open(tester, navigator, AppRoutes.editProfile);
      expect(find.text('Save changes'), findsOneWidget);

      await open(tester, navigator, AppRoutes.settings);
      expect(find.text('Receive blood request alerts'), findsOneWidget);

      await open(tester, navigator, AppRoutes.changePassword);
      expect(find.text('Current password'), findsOneWidget);
    });
  });

  group('requester (has an open request)', () {
    testWidgets('Find Blood with numbers, then Donor details', (tester) async {
      await pumpApp(tester, phone: requesterPhone);
      await tapTab(tester, 'Find Blood');
      // The open B+ request fills the filters and runs the search.
      expect(find.text('Call'), findsWidgets);

      await tester.tap(find.byIcon(Icons.chevron_right).first);
      await tester.pumpAndSettle();
      expect(find.text('Donor details'), findsOneWidget);
      expect(find.text('Contact'), findsOneWidget);
    });

    testWidgets('My Requests with an open request', (tester) async {
      await pumpApp(tester, phone: requesterPhone);
      await tapTab(tester, 'Requests');
      expect(find.text('Mark Fulfilled'), findsOneWidget);
      expect(find.text('Cancel request'), findsOneWidget);
    });

    testWidgets('Request details, owner view and its dialog', (tester) async {
      final navigator = await pumpApp(tester, phone: requesterPhone);
      await open(
        tester,
        navigator,
        AppRoutes.requestDetails,
        arguments: 'request-1',
      );
      expect(find.text('Emergency Alert'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Mark Fulfilled'));
      await tester.pumpAndSettle();
      expect(find.text('Mark as fulfilled?'), findsOneWidget);
    });
  });
}
