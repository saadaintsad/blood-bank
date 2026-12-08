import 'package:bloodbank/data/mock/mock_auth_repository.dart';
import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/providers/auth_provider.dart';
import 'package:bloodbank/screens/home/home_screen.dart';
import 'package:bloodbank/widgets/articles_link_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../helpers/layout_helpers.dart';

/// The Articles card on Home opens bloodbank.org.bd/blog, and says so
/// when it can't.
void main() {
  const title = 'Articles from Bangladesh Blood Bank';
  const subtitle = 'Tips and news from bloodbank.org.bd';
  const errorText =
      "Couldn't open the articles. Check your internet connection and try "
      'again.';
  final articlesUrl = Uri.parse('https://www.bloodbank.org.bd/blog');

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadTestFonts();
  });

  /// The card alone on a Scaffold (the snackbar needs one), with a fake
  /// launcher that records each URL and returns [opens].
  Widget cardWith(List<Uri> opened, {bool opens = true}) {
    return Scaffold(
      body: ArticlesLinkCard(
        openLink: (url) async {
          opened.add(url);
          return opens;
        },
      ),
    );
  }

  testWidgets('shows the title and the short line', (tester) async {
    await pumpAt(tester, 360, cardWith([]));

    expect(find.text(title), findsOneWidget);
    expect(find.text(subtitle), findsOneWidget);
  });

  testWidgets('a tap opens the blog URL', (tester) async {
    final opened = <Uri>[];
    await pumpAt(tester, 360, cardWith(opened));

    await tester.tap(find.text(title));
    await tester.pumpAndSettle();

    expect(opened, [articlesUrl]);
    expect(find.text(errorText), findsNothing);
  });

  testWidgets('a snackbar explains when it cannot open', (tester) async {
    final opened = <Uri>[];
    await pumpAt(tester, 360, cardWith(opened, opens: false));

    await tester.tap(find.text(title));
    await tester.pump(); // Let the snackbar start showing.

    expect(opened, [articlesUrl]);
    expect(find.text(errorText), findsOneWidget);
  });

  testWidgets('Home shows the card when logged out', (tester) async {
    final store = MockStore(today: DateTime(2026, 11, 28));
    final auth = AuthProvider(
      MockAuthRepository(store, delay: Duration.zero),
      MockDonorRepository(store, delay: Duration.zero),
    );
    await pumpAt(
      tester,
      360,
      ChangeNotifierProvider.value(value: auth, child: const HomeScreen()),
    );

    // Home is a long page: scroll down until the card is on screen.
    await tester.scrollUntilVisible(find.text(title), 200);
    expect(find.byType(ArticlesLinkCard), findsOneWidget);
    expect(find.text(subtitle), findsOneWidget);
  });
}
