import 'package:bloodbank/data/mock/mock_hospital_repository.dart';
import 'package:bloodbank/data/mock/mock_request_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:bloodbank/models/new_blood_request.dart';
import 'package:bloodbank/models/user.dart';
import 'package:bloodbank/providers/my_requests_provider.dart';
import 'package:bloodbank/providers/post_request_provider.dart';
import 'package:bloodbank/screens/requests/post_request_screen.dart';
import 'package:bloodbank/screens/requests/widgets/my_requests_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../helpers/layout_helpers.dart';

/// Layout checks for Post Request and My Requests on small phones.
///
/// Flutter reports a "RenderFlex overflowed" error when something doesn't
/// fit, and the test fails on any such error. We check the two widths from
/// CLAUDE.md: 360 dp (small Android) and 390 dp.
///
/// Widget tests can't download fonts, so Archivo is swapped for a font of
/// similar width (see test/helpers/layout_helpers.dart).
void main() {
  const widths = [360.0, 390.0];
  final today = DateTime(2026, 11, 28);
  const requester = AppUser(
    id: 'user-3',
    name: 'Sample Requester',
    phone: '01700000003',
  );

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadTestFonts();
  });

  /// A store whose Sample Requester has [openRequests] open requests.
  Future<MockRequestRepository> repositoryWith(int openRequests) async {
    final store = MockStore(today: today);
    final repository = MockRequestRepository(store, delay: Duration.zero);
    // The sample data already gives them one.
    for (var i = 1; i < openRequests; i++) {
      await repository.createRequest(
        NewBloodRequest(
          ownerId: requester.id,
          patientName: 'Sample Patient ${i + 1}',
          bloodGroup: i.isEven ? 'AB-' : 'O+',
          unitsNeeded: i + 1,
          hospital: 'Sample General Hospital',
          district: 'Chattogram',
          requiredDate: DateTime(2026, 11, 30),
          contactPhone: requester.phone,
          notes: 'Sample note: please call before coming.',
        ),
      );
    }
    return repository;
  }

  /// The sample hospital list, without the pretend delay.
  MockHospitalRepository hospitals() =>
      MockHospitalRepository(MockStore(today: today), delay: Duration.zero);

  for (final width in widths) {
    final label = width.toInt();

    testWidgets('Post Request hospital picker fits at $label dp', (
      tester,
    ) async {
      final repository = await tester.runAsync(() => repositoryWith(1));
      final post = PostRequestProvider(
        repository!,
        owner: requester,
        hospitals: hospitals(),
        clock: () => today,
      );
      await pumpAt(
        tester,
        width,
        ChangeNotifierProvider.value(
          value: post,
          child: const PostRequestScreen(),
        ),
      );
      post.setDistrict('Dhaka');
      await tester.pumpAndSettle();
      // The list is shown, with the OpenStreetMap credit under it.
      expect(find.text('Type or choose a hospital'), findsOneWidget);
      expect(find.text('Hospital data © OpenStreetMap contributors'),
          findsOneWidget);

      // "Other" adds the name box.
      post.chooseOtherHospital();
      await tester.pumpAndSettle();
      expect(find.text('Hospital name'), findsWidgets);
      await capture(tester, 'post_request_hospital_$label');

      // A district without a list goes straight to the name box.
      post.setDistrict('Khulna');
      await tester.pumpAndSettle();
      expect(find.text('No hospital list for Khulna yet. Type the name.'),
          findsOneWidget);
      expect(find.text('Hospital data © OpenStreetMap contributors'),
          findsNothing);
    });

    testWidgets('Post Request form fits at $label dp', (tester) async {
      final repository = await tester.runAsync(() => repositoryWith(1));
      await pumpAt(
        tester,
        width,
        ChangeNotifierProvider(
          create: (_) => PostRequestProvider(
            repository!,
            owner: requester,
            hospitals: hospitals(),
            clock: () => today,
          )..load(),
          child: const PostRequestScreen(),
        ),
      );
      // Press Post Request empty, so the error messages show too.
      final postButton = find.widgetWithText(FilledButton, 'Post Request');
      await tester.ensureVisible(postButton);
      await tester.tap(postButton);
      await tester.pumpAndSettle();

      expect(find.text("Choose the patient's blood group"), findsOneWidget);
      await capture(tester, 'post_request_$label');
    });

    testWidgets('Post Request limit panel fits at $label dp', (tester) async {
      final repository = await tester.runAsync(() => repositoryWith(3));
      await pumpAt(
        tester,
        width,
        ChangeNotifierProvider(
          create: (_) => PostRequestProvider(
            repository!,
            owner: requester,
            hospitals: hospitals(),
            clock: () => today,
          )..load(),
          child: const PostRequestScreen(),
        ),
      );

      expect(find.text('You have 3 open requests'), findsOneWidget);
      await capture(tester, 'limit_panel_$label');
    });

    testWidgets('My Requests fits at $label dp', (tester) async {
      final repository = await tester.runAsync(() async {
        final repository = await repositoryWith(3);
        // One closed request too, to show a closed card.
        await repository.closeRequest(
          'request-100',
          userId: requester.id,
          status: RequestStatus.fulfilled,
        );
        return repository;
      });
      await pumpAt(
        tester,
        width,
        ChangeNotifierProvider(
          create: (_) => MyRequestsProvider(
            repository!,
            userId: requester.id,
            clock: () => today,
          )..load(),
          // The list as the Requests tab shows it, under an app bar.
          child: const Scaffold(body: MyRequestsList()),
        ),
      );

      expect(find.text('Mark Fulfilled'), findsNWidgets(2));
      await capture(tester, 'my_requests_$label');
    });
  }
}
