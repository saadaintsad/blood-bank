import 'package:bloodbank/data/backend_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses Supabase only when both the URL and the key are set', () {
    const both = BackendConfig(
      supabaseUrl: 'https://example.supabase.co',
      anonKey: 'key',
    );
    const noKey = BackendConfig(
      supabaseUrl: 'https://example.supabase.co',
      anonKey: '',
    );
    const noUrl = BackendConfig(supabaseUrl: '  ', anonKey: 'key');

    expect(both.useSupabaseAuth, isTrue);
    expect(noKey.useSupabaseAuth, isFalse);
    expect(noUrl.useSupabaseAuth, isFalse);
  });

  test('tests run without env.json, so the app uses the mocks', () {
    expect(BackendConfig.fromEnvironment.useSupabaseAuth, isFalse);
  });
}
