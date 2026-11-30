/// Which backend the app talks to, decided when the app is built.
///
/// `String.fromEnvironment` reads values passed on the command line with
/// `--dart-define-from-file=env.json` (or `--dart-define=KEY=value`). They
/// are baked in at build time, so they are `const`. Without the file both
/// are empty strings and the app runs on mock data, as in the UI phase.
///
/// Only the public anon key belongs here. The service_role key bypasses
/// all security rules and must never be put into the app.
class BackendConfig {
  const BackendConfig({required this.supabaseUrl, required this.anonKey});

  /// The values passed at build time (empty when none were passed).
  static const BackendConfig fromEnvironment = BackendConfig(
    supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
    anonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
  );

  final String supabaseUrl;
  final String anonKey;

  /// True when both values are set: log in with Supabase. Otherwise the
  /// mock repositories handle accounts.
  bool get useSupabaseAuth =>
      supabaseUrl.trim().isNotEmpty && anonKey.trim().isNotEmpty;
}
