import 'package:bloodbank/data/mock/mock_donation_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/providers/donation_history_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 11, 28);

  test('loads the history with totals, newest first', () async {
    final store = MockStore(today: today);
    final repository = MockDonationRepository(store, delay: Duration.zero);
    await repository.addDonation(donorId: 'donor-3', date: today);
    final history = DonationHistoryProvider(repository, donorId: 'donor-3');

    await history.load();

    expect(history.totalDonations, 2);
    expect(history.lastDonationDate, today);
    expect(history.donations.first.date, today);
    expect(history.errorMessage, isNull);
  });

  test('a donor who never gave has an empty history', () async {
    final store = MockStore(today: today);
    final history = DonationHistoryProvider(
      MockDonationRepository(store, delay: Duration.zero),
      donorId: 'user-2',
    );

    await history.load();

    expect(history.donations, isEmpty);
    expect(history.totalDonations, 0);
    expect(history.lastDonationDate, isNull);
  });
}
