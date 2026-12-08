import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'data/backend_config.dart';
import 'data/supabase/fcm_push_notifications.dart';
import 'data/supabase/supabase_auth_repository.dart';
import 'data/supabase/supabase_donation_repository.dart';
import 'data/supabase/supabase_donor_repository.dart';
import 'data/supabase/supabase_hospital_repository.dart';
import 'data/supabase/supabase_interest_repository.dart';
import 'data/supabase/supabase_request_repository.dart';

/// Entry point: Flutter starts here and shows ReddifyApp.
///
/// With `--dart-define-from-file=env.json` (the "Supabase" launch
/// configuration) accounts, donor profiles, donations, blood requests and
/// "I'm Interested" responses are stored in Supabase, and on an Android
/// phone push notifications come through Firebase. Without it the whole
/// app runs on mock data. See data/backend_config.dart.
Future<void> main() async {
  const config = BackendConfig.fromEnvironment;

  if (!config.useSupabaseAuth) {
    runApp(const ReddifyApp());
    return;
  }

  // Supabase.initialize uses plugins (it reads the saved session from the
  // device), and plugins need Flutter's engine binding before runApp.
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: config.supabaseUrl,
    // The anon key is the public "publishable" key; this parameter takes it.
    publishableKey: config.anonKey,
  );

  final client = Supabase.instance.client;

  // Push notifications are Android only (no web push). kIsWeb is true in
  // Chrome; defaultTargetPlatform says which OS the app runs on.
  // initializeApp() with no options reads android/app/google-services.json
  // (built in by the google-services Gradle plugin).
  final pushOnThisDevice =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  if (pushOnThisDevice) await Firebase.initializeApp();
  runApp(
    ReddifyApp(
      authRepositoryBuilder: (_) => SupabaseAuthRepository(client),
      donorRepositoryBuilder: (_) => SupabaseDonorRepository(client),
      donationRepositoryBuilder: (_) => SupabaseDonationRepository(client),
      requestRepositoryBuilder: (_) => SupabaseRequestRepository(client),
      interestRepositoryBuilder: (_) => SupabaseInterestRepository(client),
      hospitalRepositoryBuilder: (_) => SupabaseHospitalRepository(client),
      // null: the mock, which receives nothing (Chrome).
      pushNotificationsBuilder: pushOnThisDevice
          ? () => FcmPushNotifications(client)
          : null,
    ),
  );
}
