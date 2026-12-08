import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_pages.dart';
import 'data/mock/mock_auth_repository.dart';
import 'data/mock/mock_donation_repository.dart';
import 'data/mock/mock_donor_repository.dart';
import 'data/mock/mock_hospital_repository.dart';
import 'data/mock/mock_interest_repository.dart';
import 'data/mock/mock_push_notifications.dart';
import 'data/mock/mock_request_repository.dart';
import 'data/mock/mock_store.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/donation_repository.dart';
import 'data/repositories/donor_repository.dart';
import 'data/repositories/hospital_repository.dart';
import 'data/repositories/interest_repository.dart';
import 'data/repositories/push_notifications.dart';
import 'data/repositories/request_repository.dart';
import 'providers/auth_provider.dart';
import 'providers/main_tab_provider.dart';
import 'screens/auth/donor_registration/donor_registration_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/seeker_signup_screen.dart';
import 'screens/donor/donor_details_screen.dart';
import 'screens/home/root_screen.dart';
import 'screens/profile/change_password_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'theme/app_theme.dart';
import 'utils/app_routes.dart';
import 'utils/constants.dart';
import 'widgets/phone_frame.dart';
import 'widgets/push_message_listener.dart';

/// The root widget of Reddify.
///
/// It creates the repositories and app-wide providers, sets the theme and
/// lists every screen the app can navigate to (the routes).
class ReddifyApp extends StatefulWidget {
  const ReddifyApp({
    super.key,
    this.authRepositoryBuilder,
    this.donorRepositoryBuilder,
    this.donationRepositoryBuilder,
    this.requestRepositoryBuilder,
    this.interestRepositoryBuilder,
    this.hospitalRepositoryBuilder,
    this.pushNotificationsBuilder,
  });

  /// Makes the AuthRepository. main.dart passes a Supabase one when
  /// env.json was given; when null (tests, or a plain `flutter run`) the
  /// mock is used. It receives the shared MockStore because the mock
  /// needs it; the Supabase version ignores it.
  final AuthRepository Function(MockStore store)? authRepositoryBuilder;

  /// Makes the DonorRepository, like [authRepositoryBuilder].
  final DonorRepository Function(MockStore store)? donorRepositoryBuilder;

  /// Makes the DonationRepository, like [authRepositoryBuilder].
  final DonationRepository Function(MockStore store)? donationRepositoryBuilder;

  /// Makes the RequestRepository, like [authRepositoryBuilder].
  final RequestRepository Function(MockStore store)? requestRepositoryBuilder;

  /// Makes the InterestRepository ("I'm Interested" and "Did you
  /// donate?"), like [authRepositoryBuilder].
  final InterestRepository Function(MockStore store)? interestRepositoryBuilder;

  /// Makes the HospitalRepository (the hospital list on Post Request),
  /// like [authRepositoryBuilder].
  final HospitalRepository Function(MockStore store)? hospitalRepositoryBuilder;

  /// Makes the push notifications. main.dart passes the Firebase one on
  /// Android in Supabase mode; otherwise nothing arrives (the mock).
  final PushNotifications Function()? pushNotificationsBuilder;

  @override
  State<ReddifyApp> createState() => _ReddifyAppState();
}

// Stateful so the store is created once and kept, not rebuilt each time
// this widget rebuilds.
class _ReddifyAppState extends State<ReddifyApp> {
  // One shared in-memory "database" for every mock repository, so a donor
  // profile saved by one is seen by the others.
  final MockStore _store = MockStore();

  // Handles to the Navigator and the snackbar host, so push notifications
  // (PushMessageListener, which sits above the Navigator) can open screens
  // and show snackbars.
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  PushNotifications _createPushNotifications() {
    final builder = widget.pushNotificationsBuilder;
    return builder == null ? MockPushNotifications() : builder();
  }

  // Supabase or mock accounts, donor profiles, donations, requests and
  // "I'm Interested" responses; see BackendConfig.
  AuthRepository _createAuthRepository() {
    final builder = widget.authRepositoryBuilder;
    return builder == null ? MockAuthRepository(_store) : builder(_store);
  }

  DonorRepository _createDonorRepository() {
    final builder = widget.donorRepositoryBuilder;
    return builder == null ? MockDonorRepository(_store) : builder(_store);
  }

  DonationRepository _createDonationRepository() {
    final builder = widget.donationRepositoryBuilder;
    return builder == null ? MockDonationRepository(_store) : builder(_store);
  }

  HospitalRepository _createHospitalRepository() {
    final builder = widget.hospitalRepositoryBuilder;
    return builder == null ? MockHospitalRepository(_store) : builder(_store);
  }

  // The mock needs to ask the app's DonorRepository whether a viewer is
  // a donor (for the seeker's phone), so it is passed in.
  RequestRepository _createRequestRepository(DonorRepository donors) {
    final builder = widget.requestRepositoryBuilder;
    return builder == null
        ? MockRequestRepository(_store, donors: donors)
        : builder(_store);
  }

  // The mock asks the app's other repositories about requests, donor
  // profiles and donations, so they are passed in.
  InterestRepository _createInterestRepository(BuildContext context) {
    final builder = widget.interestRepositoryBuilder;
    if (builder != null) return builder(_store);
    return MockInterestRepository(
      _store,
      requests: context.read<RequestRepository>(),
      donors: context.read<DonorRepository>(),
      donations: context.read<DonationRepository>(),
    );
  }

  @override
  Widget build(BuildContext context) {
    // MultiProvider puts several providers above the whole app. Any screen
    // can then read them with context.read / context.watch. Moving a
    // feature to Supabase only changes the repository created here.
    return MultiProvider(
      providers: [
        // Plain Provider: hands out an object that never changes.
        Provider<DonorRepository>(create: (_) => _createDonorRepository()),
        Provider<DonationRepository>(
          create: (_) => _createDonationRepository(),
        ),
        // context.read finds providers listed earlier.
        Provider<RequestRepository>(
          create: (context) =>
              _createRequestRepository(context.read<DonorRepository>()),
        ),
        Provider<InterestRepository>(create: _createInterestRepository),
        Provider<HospitalRepository>(
          create: (_) => _createHospitalRepository(),
        ),
        Provider<PushNotifications>(create: (_) => _createPushNotifications()),
        // ChangeNotifierProvider: also rebuilds listeners when it changes.
        // `..restoreSession()` (Dart's cascade) calls restoreSession on
        // the new AuthProvider and still hands the provider itself to
        // ChangeNotifierProvider. It logs back in from a saved session.
        ChangeNotifierProvider(
          create: (context) => AuthProvider(
            _createAuthRepository(),
            context.read<DonorRepository>(),
            push: context.read<PushNotifications>(),
          )..restoreSession(),
        ),
        // Which bottom navigation tab is showing. Up here (not inside the
        // tabs) so screens pushed on top can switch tabs too.
        ChangeNotifierProvider(create: (_) => MainTabProvider()),
      ],
      child: MaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        navigatorKey: _navigatorKey,
        scaffoldMessengerKey: _messengerKey,
        // `builder` wraps whatever page is showing (the Navigator), so every
        // screen, dialog and snackbar appears inside the phone frame. The
        // listener shows pushes and opens the screen a tapped push is for.
        builder: (context, child) => PhoneFrame(
          child: PushMessageListener(
            navigatorKey: _navigatorKey,
            messengerKey: _messengerKey,
            child: child!,
          ),
        ),
        // Named routes (the table is appRoutes, below). Screens open each
        // other with Navigator.pushNamed(context, name), which puts the new
        // screen on top of a stack; pop() goes back.
        initialRoute: AppRoutes.home,
        routes: appRoutes,
      ),
    );
  }
}

/// Every named route: each name maps to a function that builds a screen.
/// `buildPostRequestPage` without brackets passes the function itself,
/// which Flutter calls with a BuildContext when the route opens.
///
/// A top-level value (not inside ReddifyApp) so tests can build an app
/// with the same routes around their own mock repositories.
final Map<String, WidgetBuilder> appRoutes = {
  // Home when logged out, the bottom navigation when logged in.
  AppRoutes.home: (_) => const RootScreen(),
  AppRoutes.login: (_) => const LoginScreen(),
  AppRoutes.seekerSignup: (_) => const SeekerSignupScreen(),
  AppRoutes.donorRegistration: (_) => const DonorRegistrationScreen(),
  // The builders below (app_pages.dart) give each screen a fresh
  // provider per visit. Find Blood, Requests and the Dashboard are
  // tabs of MainShell, not routes: open them with showTab.
  AppRoutes.donorDetails: (_) => const DonorDetailsScreen(),
  AppRoutes.postRequest: buildPostRequestPage,
  AppRoutes.requestDetails: buildRequestDetailsPage,
  AppRoutes.donationHistory: buildDonationHistoryPage,
  AppRoutes.addDonation: buildAddDonationPage,
  // Profile and Change password read and save through the
  // app-wide AuthProvider, so they need no provider of their own.
  AppRoutes.profile: (_) => const ProfileScreen(),
  AppRoutes.editProfile: buildEditProfilePage,
  AppRoutes.settings: buildSettingsPage,
  AppRoutes.changePassword: (_) => const ChangePasswordScreen(),
};
