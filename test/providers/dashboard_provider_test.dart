import 'package:bloodbank/data/mock/mock_donation_repository.dart';
import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_interest_repository.dart';
import 'package:bloodbank/data/mock/mock_request_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:bloodbank/models/user.dart';
import 'package:bloodbank/providers/dashboard_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 11, 28);
  final now = DateTime(2026, 11, 28, 10);

  const seeker = AppUser(id: 'user-1', name: 'Sample Seeker', phone: '0');
  const donor = AppUser(
    id: 'user-2',
    name: 'Sample Donor',
    phone: '01700000002',
    isDonor: true,
  );
  const requester = AppUser(
    id: 'user-3',
    name: 'Sample Requester',
    phone: '01700000003',
  );

  late MockStore store;

  DashboardProvider dashboardFor(AppUser user) {
    return DashboardProvider(
      MockRequestRepository(store, delay: Duration.zero),
      MockDonorRepository(store, delay: Duration.zero),
      MockDonationRepository(store, delay: Duration.zero),
      MockInterestRepository(store, delay: Duration.zero),
      user: user,
      clock: () => store.now,
    );
  }

  setUp(() => store = MockStore(today: today, now: now));

  test('a seeker gets no donor section', () async {
    final dashboard = dashboardFor(seeker);
    await dashboard.load();

    expect(dashboard.isDonor, isFalse);
    expect(dashboard.status, isNull);
    expect(dashboard.donateQuestions, isEmpty);
    expect(dashboard.recentRequests, isEmpty);
  });

  test('a requester sees their request with its status', () async {
    final dashboard = dashboardFor(requester);
    await dashboard.load();

    expect(dashboard.recentRequests.single.id, 'request-1');
    expect(
      dashboard.statusOf(dashboard.recentRequests.single),
      RequestStatus.open,
    );
    expect(dashboard.openRequestCount, 1);
  });

  test('Sample Donor: Green, no donations, one old question', () async {
    final dashboard = dashboardFor(donor);
    await dashboard.load();

    expect(dashboard.isDonor, isTrue);
    expect(dashboard.status, DonorStatus.available);
    expect(dashboard.totalDonations, 0);
    expect(dashboard.lastDonationDate, isNull);
    final question = dashboard.donateQuestions.single;
    expect(dashboard.isPastFallback(question), isTrue);
    expect(dashboard.isHiddenUntilAnswered, isFalse);
    // request-3 was needed yesterday, so Yes starts on that day.
    expect(dashboard.defaultYesDate(question), DateTime(2026, 11, 27));
  });

  test('answering Yes updates the status, totals and questions', () async {
    final dashboard = dashboardFor(donor);
    await dashboard.load();
    final question = dashboard.donateQuestions.single;

    final error = await dashboard.answerYes(question, DateTime(2026, 11, 27));

    expect(error, isNull);
    expect(dashboard.donateQuestions, isEmpty);
    expect(dashboard.totalDonations, 1);
    expect(dashboard.lastDonationDate, DateTime(2026, 11, 27));
    expect(dashboard.status, DonorStatus.recentlyDonated);
    // Male donor: 84 days from 27 Nov, counted from 28 Nov.
    expect(dashboard.daysUntilAvailable, 83);
  });

  test('answering No leaves everything else as it was', () async {
    final dashboard = dashboardFor(donor);
    await dashboard.load();

    await dashboard.answerNo(dashboard.donateQuestions.single);

    expect(dashboard.donateQuestions, isEmpty);
    expect(dashboard.totalDonations, 0);
    expect(dashboard.status, DonorStatus.available);
  });

  test('the switch moves between Green and Red', () async {
    final dashboard = dashboardFor(donor);
    await dashboard.load();

    await dashboard.setAvailable(false);
    expect(dashboard.status, DonorStatus.notAvailable);
    expect(dashboard.isSwitchedOn, isFalse);

    await dashboard.setAvailable(true);
    expect(dashboard.status, DonorStatus.available);
    expect(dashboard.isSwitchedOn, isTrue);
  });

  test('a Yellow donor shows the days left', () async {
    // Tanvir (donor-2, male) gave 40 days ago: 44 days left.
    const tanvir = AppUser(id: 'donor-2', name: 'Tanvir', phone: '0');
    final dashboard = dashboardFor(tanvir);
    await dashboard.load();

    expect(dashboard.status, DonorStatus.recentlyDonated);
    expect(dashboard.daysUntilAvailable, 44);
    expect(dashboard.totalDonations, 1);
  });
}
