import 'package:bloodbank/data/supabase/auth_email.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a normalized number becomes a reddify.app email', () {
    expect(authEmailForPhone('01712345678'), '01712345678@reddify.app');
  });

  test('the number can be read back from the email', () {
    final email = authEmailForPhone('01912345678');
    expect(phoneFromAuthEmail(email), '01912345678');
  });

  test('emails on other domains, or none, give no number', () {
    expect(phoneFromAuthEmail('01712345678@example.com'), isNull);
    expect(phoneFromAuthEmail(null), isNull);
  });
}
