import 'package:bloodbank/data/mock/mock_auth_repository.dart';
import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_push_notifications.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/data/mock/sample_users.dart';
import 'package:bloodbank/providers/auth_provider.dart';
import 'package:flutter_test/flutter_test.dart';

/// When AuthProvider starts and stops push notifications.
void main() {
  // [log] collects 'start', 'stop' and 'auth logOut' in the order they
  // happen, from both the push mock and the account mock.
  AuthProvider providerWith(
    MockPushNotifications push, {
    List<String>? log,
  }) {
    final store = MockStore();
    return AuthProvider(
      _LoggingAuthRepository(store, log ?? push.calls),
      MockDonorRepository(store, delay: Duration.zero),
      push: push,
    );
  }

  test('starts push notifications after logging in', () async {
    final push = MockPushNotifications();
    final auth = providerWith(push);

    await auth.logIn(phone: '01700000002', password: samplePassword);

    expect(push.calls, ['start']);
  });

  test('does not start them when the login fails', () async {
    final push = MockPushNotifications();
    final auth = providerWith(push);

    await auth.logIn(phone: '01700000002', password: 'wrong-pass');

    expect(push.calls, isEmpty);
  });

  test('starts them after signing up', () async {
    final push = MockPushNotifications();
    final auth = providerWith(push);

    await auth.signUp(
      name: 'Test User',
      phone: '01811111111',
      password: samplePassword,
    );

    expect(push.calls, ['start']);
  });

  test('removes the token before the session ends on log out', () async {
    final push = MockPushNotifications();
    final auth = providerWith(push);
    await auth.logIn(phone: '01700000002', password: samplePassword);

    await auth.logOut();

    // 'stop' must come before the account logs out, or the server would
    // refuse to delete the token.
    expect(push.calls, ['start', 'stop', 'auth logOut']);
  });

  test('a push problem never stops the login', () async {
    final push = MockPushNotifications(failStart: true);
    final auth = providerWith(push);

    final success = await auth.logIn(
      phone: '01700000002',
      password: samplePassword,
    );
    // Let the ignored error from start() go by.
    await Future<void>.delayed(Duration.zero);

    expect(success, isTrue);
    expect(auth.isLoggedIn, isTrue);
    expect(auth.errorMessage, isNull);
  });
}

/// The mock account service, also noting when logOut runs.
class _LoggingAuthRepository extends MockAuthRepository {
  _LoggingAuthRepository(super.store, this._log)
    : super(delay: Duration.zero);

  final List<String> _log;

  @override
  Future<void> logOut() async {
    _log.add('auth logOut');
  }
}
