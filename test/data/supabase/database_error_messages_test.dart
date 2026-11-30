import 'package:bloodbank/data/supabase/auth_error_messages.dart';
import 'package:bloodbank/data/supabase/database_error_messages.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

void main() {
  supabase.PostgrestException dbError(String code, [String message = 'x']) =>
      supabase.PostgrestException(message: message, code: code);

  test('our own database rules show their message as it is', () {
    expect(
      databaseErrorMessage(
        dbError('P0001', 'Donors must be 18 to 60 years old.'),
      ),
      'Donors must be 18 to 60 years old.',
    );
  });

  test('a failed column check asks the user to check their details', () {
    expect(databaseErrorMessage(dbError('23514')), invalidDetailsMessage);
  });

  test('other database errors never show server text', () {
    expect(
      databaseErrorMessage(dbError('42501', 'permission denied for table')),
      genericErrorMessage,
    );
  });

  test('anything else gets the generic message', () {
    expect(databaseErrorMessage(StateError('bug')), genericErrorMessage);
  });
}
