import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:bloodbank/providers/settings_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MockStore store;

  setUp(() => store = MockStore(today: DateTime(2026, 11, 28)));

  Future<SettingsProvider> loadedFor(String userId) async {
    final settings = SettingsProvider(
      MockDonorRepository(store, delay: Duration.zero),
      userId: userId,
    );
    await settings.load();
    return settings;
  }

  test('a donor starts with alerts on and available', () async {
    final settings = await loadedFor('user-2'); // Sample Donor

    expect(settings.isDonor, isTrue);
    expect(settings.receiveAlerts, isTrue);
    expect(settings.isSwitchedOn, isTrue);
  });

  test('a seeker is not a donor, so has no switches', () async {
    final settings = await loadedFor('user-1'); // Sample Seeker

    expect(settings.isDonor, isFalse);
    expect(settings.errorMessage, isNull);
  });

  test('turning alerts off saves it and keeps availability', () async {
    final settings = await loadedFor('user-2');

    final error = await settings.setReceiveAlerts(false);

    expect(error, isNull);
    expect(settings.receiveAlerts, isFalse);
    expect(settings.isSwitchedOn, isTrue);
    expect(settings.isSavingAlerts, isFalse);
    expect(store.donorProfilesByUserId['user-2']!.receiveAlerts, isFalse);
  });

  test('turning availability off sets Red and keeps alerts', () async {
    final settings = await loadedFor('user-2');

    final error = await settings.setAvailable(false);

    expect(error, isNull);
    expect(settings.isSwitchedOn, isFalse);
    expect(settings.receiveAlerts, isTrue);
    expect(
      store.donorProfilesByUserId['user-2']!.status,
      DonorStatus.notAvailable,
    );
  });

  test('a seeker changing alerts gets a message, not a crash', () async {
    final settings = await loadedFor('user-1');

    final error = await settings.setReceiveAlerts(false);

    expect(error, 'You are not registered as a donor.');
  });
}
