import 'package:bloodbank/data/mock/mock_auth_repository.dart';
import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/data/mock/sample_users.dart';
import 'package:bloodbank/data/repositories/donor_repository.dart';
import 'package:bloodbank/providers/auth_provider.dart';
import 'package:bloodbank/providers/edit_profile_provider.dart';
import 'package:bloodbank/providers/main_tab_provider.dart';
import 'package:bloodbank/providers/settings_provider.dart';
import 'package:bloodbank/screens/profile/change_password_screen.dart';
import 'package:bloodbank/screens/profile/edit_profile_screen.dart';
import 'package:bloodbank/screens/profile/profile_screen.dart';
import 'package:bloodbank/screens/profile/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../helpers/layout_helpers.dart';

/// Layout checks for Profile, Edit profile, Settings and Change password
/// at 360 dp and 390 dp (see test/screens/requests/requests_layout_test.dart
/// for how they work).
void main() {
  const widths = [360.0, 390.0];
  const donorPhone = '01700000002'; // Sample Donor
  const seekerPhone = '01700000001'; // Sample Seeker

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadTestFonts();
  });

  /// Logs in to a fresh store, then puts the app-wide providers above
  /// [screen] (built by [build], which can read them).
  Future<Widget> loggedIn(
    WidgetTester tester,
    String phone,
    Widget Function(BuildContext context) build,
  ) async {
    final store = MockStore(today: DateTime(2026, 11, 28));
    final donors = MockDonorRepository(store, delay: Duration.zero);
    final auth = AuthProvider(
      MockAuthRepository(store, delay: Duration.zero),
      donors,
    );
    // Real async work (the mock's Future.delayed) runs in runAsync.
    await tester.runAsync(
      () => auth.logIn(phone: phone, password: samplePassword),
    );
    return MultiProvider(
      providers: [
        Provider<DonorRepository>.value(value: donors),
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(create: (_) => MainTabProvider()),
      ],
      child: Builder(builder: build),
    );
  }

  Widget settingsScreen(BuildContext context) => ChangeNotifierProvider(
    create: (context) => SettingsProvider(
      context.read<DonorRepository>(),
      userId: context.read<AuthProvider>().currentUser!.id,
    )..load(),
    child: const SettingsScreen(),
  );

  Widget editScreen(BuildContext context) {
    final auth = context.read<AuthProvider>();
    return ChangeNotifierProvider(
      create: (_) => EditProfileProvider(
        user: auth.currentUser!,
        profile: auth.donorProfile,
      ),
      child: const EditProfileScreen(),
    );
  }

  for (final width in widths) {
    final label = width.toInt();

    testWidgets('donor profile fits at $label dp', (tester) async {
      final screen = await loggedIn(
        tester,
        donorPhone,
        (_) => const ProfileScreen(),
      );
      await pumpAt(tester, width, screen);

      expect(find.text('Donor details'), findsOneWidget);
      expect(find.text('Badda, Dhaka'), findsNWidgets(2));
      expect(find.text('Edit profile'), findsOneWidget);
      await capture(tester, 'profile_donor_$label');
    });

    testWidgets('seeker profile fits at $label dp', (tester) async {
      final screen = await loggedIn(
        tester,
        seekerPhone,
        (_) => const ProfileScreen(),
      );
      await pumpAt(tester, width, screen);

      expect(find.text('SEEKER ACCOUNT'), findsOneWidget);
      expect(find.text('Donor details'), findsNothing);
      await capture(tester, 'profile_seeker_$label');
    });

    testWidgets('donor edit profile fits at $label dp', (tester) async {
      final screen = await loggedIn(tester, donorPhone, editScreen);
      await pumpAt(tester, width, screen);

      expect(find.text('Where you live'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
      await capture(tester, 'edit_profile_donor_$label');
    });

    testWidgets('empty name shows an error at $label dp', (tester) async {
      final screen = await loggedIn(tester, seekerPhone, editScreen);
      await pumpAt(tester, width, screen);
      await tester.enterText(find.byType(TextFormField).first, '');
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();

      expect(find.text('Name is required'), findsOneWidget);
      await capture(tester, 'edit_profile_seeker_error_$label');
    });

    testWidgets('donor settings fit at $label dp', (tester) async {
      final screen = await loggedIn(tester, donorPhone, settingsScreen);
      await pumpAt(tester, width, screen);

      expect(find.text('Receive blood request alerts'), findsOneWidget);
      expect(find.text('Available to donate'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
      await capture(tester, 'settings_donor_$label');
    });

    testWidgets('seeker settings fit at $label dp', (tester) async {
      final screen = await loggedIn(tester, seekerPhone, settingsScreen);
      await pumpAt(tester, width, screen);

      expect(find.text('Receive blood request alerts'), findsNothing);
      expect(find.text('Register as Donor'), findsOneWidget);
      await capture(tester, 'settings_seeker_$label');
    });

    testWidgets('log out dialog fits at $label dp', (tester) async {
      final screen = await loggedIn(tester, donorPhone, settingsScreen);
      await pumpAt(tester, width, screen);
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      expect(find.text('Log out?'), findsOneWidget);
      await capture(tester, 'settings_logout_dialog_$label');
    });

    testWidgets('change password errors fit at $label dp', (tester) async {
      final screen = await loggedIn(
        tester,
        donorPhone,
        (_) => const ChangePasswordScreen(),
      );
      await pumpAt(tester, width, screen);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(1), 'short');
      await tester.enterText(fields.at(2), 'other');
      await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
      await tester.pumpAndSettle();

      expect(find.text('Current password is required'), findsOneWidget);
      expect(find.text('Use at least 8 characters'), findsOneWidget);
      expect(find.text('Passwords do not match'), findsOneWidget);
      await capture(tester, 'change_password_errors_$label');
    });
  }
}
