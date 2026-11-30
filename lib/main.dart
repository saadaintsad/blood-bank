import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'data/backend_config.dart';
import 'data/supabase/supabase_auth_repository.dart';
import 'data/supabase/supabase_donation_repository.dart';
import 'data/supabase/supabase_donor_repository.dart';
import 'data/supabase/supabase_request_repository.dart';

/// Entry point: Flutter starts here and shows ReddifyApp.
///
/// With `--dart-define-from-file=env.json` (the "Supabase" launch
/// configuration) accounts, donor profiles, donations and blood requests
/// are stored in Supabase; "I'm Interested" responses are still mock.
/// Without it the whole app runs on mock data. See
/// data/backend_config.dart.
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
  runApp(
    ReddifyApp(
      authRepositoryBuilder: (_) => SupabaseAuthRepository(client),
      donorRepositoryBuilder: (_) => SupabaseDonorRepository(client),
      donationRepositoryBuilder: (_) => SupabaseDonationRepository(client),
      // Closing a real request also updates the mock responses to it
      // (MockStore.applyRequestClosed), until responses move to Supabase.
      requestRepositoryBuilder: (store) => SupabaseRequestRepository(
        client,
        onRequestClosed: store.applyRequestClosed,
      ),
    ),
  );
}
