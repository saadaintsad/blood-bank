import 'package:bloodbank/data/mock/mock_donation_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/providers/add_donation_provider.dart';
import 'package:bloodbank/providers/donation_history_provider.dart';
import 'package:bloodbank/screens/donor/add_donation_screen.dart';
import 'package:bloodbank/screens/donor/donation_history_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../helpers/layout_helpers.dart';

/// Layout checks for Donation history and Add donation at 360 dp and
/// 390 dp.
void main() {
  const widths = [360.0, 390.0];
  final today = DateTime(2026, 11, 28);

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadTestFonts();
  });

  Widget historyFor(String donorId, MockStore store) {
    return ChangeNotifierProvider(
      create: (_) => DonationHistoryProvider(
        MockDonationRepository(store, delay: Duration.zero),
        donorId: donorId,
      )..load(),
      child: const DonationHistoryScreen(),
    );
  }

  for (final width in widths) {
    final label = width.toInt();

    testWidgets('history with entries fits at $label dp', (tester) async {
      final store = MockStore(today: today);
      await tester.runAsync(
        () => MockDonationRepository(store, delay: Duration.zero).addDonation(
          donorId: 'donor-3',
          date: DateTime(2026, 11, 20),
          place: 'Sample Hospital',
          note: 'Sample note: gave at the morning camp.',
        ),
      );
      await pumpAt(tester, width, historyFor('donor-3', store));

      expect(find.text('2 donations'), findsOneWidget);
      expect(find.text('From registration'), findsOneWidget);
      await capture(tester, 'donation_history_$label');
    });

    testWidgets('empty history fits at $label dp', (tester) async {
      await pumpAt(
        tester,
        width,
        historyFor('user-2', MockStore(today: today)),
      );

      expect(find.text('No donations recorded yet'), findsOneWidget);
      await capture(tester, 'donation_history_empty_$label');
    });

    testWidgets('Add donation form fits at $label dp', (tester) async {
      final store = MockStore(today: today);
      await pumpAt(
        tester,
        width,
        ChangeNotifierProvider(
          create: (_) => AddDonationProvider(
            MockDonationRepository(store, delay: Duration.zero),
            donorId: 'user-2',
            clock: () => today,
          ),
          child: const AddDonationScreen(),
        ),
      );
      // Save empty, so the date error shows too.
      await tester.tap(find.widgetWithText(FilledButton, 'Save donation'));
      await tester.pumpAndSettle();

      expect(find.text('Choose the date you donated'), findsOneWidget);
      await capture(tester, 'add_donation_$label');
    });
  }
}
