import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/screens/requests/widgets/directions_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // request-1 is linked to "Sample Hospital" on the sample list.
  final request = MockStore(today: DateTime(2026, 12, 8))
      .requestsById['request-1']!;

  Widget host(Future<bool> Function(Uri) openLink) {
    return MaterialApp(
      home: Scaffold(
        body: DirectionsButton(request: request, openLink: openLink),
      ),
    );
  }

  testWidgets('opens Maps at the hospital point', (tester) async {
    Uri? opened;
    await tester.pumpWidget(
      host((uri) async {
        opened = uri;
        return true;
      }),
    );

    await tester.tap(find.text('Get directions'));
    await tester.pump();

    expect(opened!.queryParameters['destination'], '23.7465,90.376');
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('says so when Maps cannot open', (tester) async {
    await tester.pumpWidget(host((_) async => false));

    await tester.tap(find.text('Get directions'));
    await tester.pump();

    expect(
      find.text("Couldn't open Google Maps. Please try again."),
      findsOneWidget,
    );
  });
}
