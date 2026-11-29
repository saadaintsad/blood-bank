import 'package:bloodbank/data/mock/mock_auth_repository.dart';
import 'package:bloodbank/data/mock/mock_donation_repository.dart';
import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_interest_repository.dart';
import 'package:bloodbank/data/mock/mock_request_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:bloodbank/models/user.dart';
import 'package:bloodbank/providers/auth_provider.dart';
import 'package:bloodbank/providers/dashboard_provider.dart';
import 'package:bloodbank/screens/dashboard/dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../helpers/layout_helpers.dart';

/// Layout checks for the Dashboard at 360 dp and 390 dp (see
/// test/screens/requests/requests_layout_test.dart for how they work).
void main() {
  const widths = [360.0, 390.0];
  final today = DateTime(2026, 11, 28);
  final now = DateTime(2026, 11, 28, 10);

  const sampleDonor = AppUser(
    id: 'user-2',
    name: 'Sample Donor',
    phone: '01700000002',
    isDonor: true,
  );
  const seeker = AppUser(
    id: 'user-1',
    name: 'Sample Seeker',
    phone: '01700000001',
  );
  const requester = AppUser(
    id: 'user-3',
    name: 'Sample Requester',
    phone: '01700000003',
  );
  const tanvir = AppUser(
    id: 'donor-2',
    name: 'Tanvir',
    phone: '01700000102',
    isDonor: true,
  );

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadTestFonts();
  });

  /// The Dashboard for [user], on a fresh store.
  Widget dashboardFor(AppUser user, {MockStore? store}) {
    final data = store ?? MockStore(today: today, now: now);
    final donors = MockDonorRepository(data, delay: Duration.zero);
    return ChangeNotifierProvider(
      // The profile card reads the app-wide user from AuthProvider. Nobody
      // is logged in here, so it falls back to the Dashboard's [user].
      create: (_) =>
          AuthProvider(MockAuthRepository(data, delay: Duration.zero), donors),
      child: ChangeNotifierProvider(
        create: (_) => DashboardProvider(
          MockRequestRepository(data, delay: Duration.zero),
          donors,
          MockDonationRepository(data, delay: Duration.zero),
          MockInterestRepository(data, delay: Duration.zero),
          user: user,
          clock: () => data.now,
        )..load(),
        child: const DashboardScreen(),
      ),
    );
  }

  for (final width in widths) {
    final label = width.toInt();

    testWidgets('donor with a question fits at $label dp', (tester) async {
      await pumpAt(tester, width, dashboardFor(sampleDonor));

      expect(find.text('Did you successfully donate blood?'), findsOneWidget);
      expect(find.text('Available to donate'), findsOneWidget);
      expect(find.text('Open Requests in Dhaka'), findsOneWidget);
      await capture(tester, 'dashboard_donor_$label');
    });

    testWidgets('donor waiting for an answer fits at $label dp', (
      tester,
    ) async {
      // Sample Donor taps on request-1, which is then fulfilled: the
      // question is new, so the card says they are hidden.
      final store = MockStore(today: today, now: now);
      await tester.runAsync(() async {
        await MockInterestRepository(
          store,
          delay: Duration.zero,
        ).expressInterest('request-1', donorId: 'user-2');
        await MockRequestRepository(store, delay: Duration.zero).closeRequest(
          'request-1',
          userId: 'user-3',
          status: RequestStatus.fulfilled,
        );
      });
      await pumpAt(tester, width, dashboardFor(sampleDonor, store: store));

      expect(find.text('Did you successfully donate blood?'), findsNWidgets(2));
      expect(find.textContaining('above (at most 24 hours)'), findsOneWidget);
      await capture(tester, 'dashboard_donor_waiting_$label');
    });

    testWidgets('Yes date dialog fits at $label dp', (tester) async {
      await pumpAt(tester, width, dashboardFor(sampleDonor));
      await tester.tap(find.widgetWithText(FilledButton, 'Yes'));
      await tester.pumpAndSettle();

      expect(find.text('Thank you for donating'), findsOneWidget);
      expect(find.text('27 Nov 2026'), findsOneWidget);
      await capture(tester, 'dashboard_yes_dialog_$label');
    });

    testWidgets('Yellow donor fits at $label dp', (tester) async {
      await pumpAt(tester, width, dashboardFor(tanvir));

      expect(find.text('Available in 44 days'), findsOneWidget);
      await capture(tester, 'dashboard_yellow_$label');
    });

    testWidgets('seeker without requests fits at $label dp', (tester) async {
      await pumpAt(tester, width, dashboardFor(seeker));

      expect(find.text('Become a Donor'), findsOneWidget);
      expect(find.text('No requests yet'), findsOneWidget);
      await capture(tester, 'dashboard_seeker_$label');
    });

    testWidgets('requester fits at $label dp', (tester) async {
      await pumpAt(tester, width, dashboardFor(requester));

      expect(find.text('Sample Patient'), findsOneWidget);
      await capture(tester, 'dashboard_requester_$label');
    });
  }
}
