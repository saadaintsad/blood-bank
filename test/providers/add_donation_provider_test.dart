import 'package:bloodbank/data/mock/mock_donation_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/providers/add_donation_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 11, 28);

  AddDonationProvider formFor(MockStore store) => AddDonationProvider(
    MockDonationRepository(store, delay: Duration.zero),
    donorId: 'user-2',
    clock: () => DateTime(2026, 11, 28, 15),
  );

  test('the date is required, and errors show only after Save', () async {
    final form = formFor(MockStore(today: today));
    expect(form.showErrors, isFalse);

    expect(await form.submit(), isNull);
    expect(form.showErrors, isTrue);
    expect(form.dateError, isNotNull);
  });

  test('saves with the optional fields', () async {
    final store = MockStore(today: today);
    final form = formFor(store)
      ..setDate(DateTime(2026, 11, 20))
      ..place = 'Sample Hospital'
      ..note = 'Sample note';

    final donation = await form.submit();

    expect(donation, isNotNull);
    expect(donation!.place, 'Sample Hospital');
    expect(donation.note, 'Sample note');
    expect(store.donationsById.values.where((d) => d.donorId == 'user-2'), [
      donation,
    ]);
  });

  test('a future date is caught before saving', () async {
    final form = formFor(MockStore(today: today))
      ..setDate(DateTime(2026, 11, 29));

    expect(await form.submit(), isNull);
    expect(form.dateError, "The date can't be in the future");
  });

  test('today counts as today, whatever the time', () {
    final form = formFor(MockStore(today: today));
    expect(form.today, today);
  });
}
