import 'package:bloodbank/data/curated/curated_article_repository.dart';
import 'package:bloodbank/data/repositories/article_repository.dart';
import 'package:bloodbank/models/blood_bank_link.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:bloodbank/models/news_article.dart';
import 'package:bloodbank/providers/articles_provider.dart';
import 'package:bloodbank/screens/articles/articles_screen.dart';
import 'package:bloodbank/screens/articles/widgets/news_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../helpers/layout_helpers.dart';

/// A repository that always fails, to check the error state.
class _FailingArticleRepository implements ArticleRepository {
  @override
  Future<List<NewsArticle>> getNews() async =>
      throw const ArticleException('boom');

  @override
  Future<List<BloodBankLink>> getBloodBankLinks() async =>
      throw const ArticleException('boom');
}

/// Layout checks for the Articles screen at 360 dp and 390 dp (see
/// test/screens/profile/profile_layout_test.dart for how they work).
/// A layout problem such as text running out of its box makes the test fail.
void main() {
  const widths = [360.0, 390.0];

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadTestFonts();
  });

  Widget articlesScreen(ArticleRepository repository) {
    return ChangeNotifierProvider(
      create: (_) => ArticlesProvider(repository)..load(),
      child: const ArticlesScreen(),
    );
  }

  for (final width in widths) {
    group('at ${width.toInt()} dp', () {
      testWidgets('News tab shows stories and the filter chips', (
        tester,
      ) async {
        await pumpAt(tester, width, articlesScreen(CuratedArticleRepository()));
        await capture(tester, 'articles_news_${width.toInt()}');

        expect(find.widgetWithText(ChoiceChip, 'All'), findsOneWidget);
        expect(find.widgetWithText(ChoiceChip, 'World'), findsOneWidget);
        expect(find.widgetWithText(ChoiceChip, 'Bangladesh'), findsOneWidget);
        // The newest story is first; AABB's is the fifth (a world story).
        expect(
          find.text(
            'Free blood grouping and donation drive at Dhaka University',
          ),
          findsOneWidget,
        );
        expect(
          find.text('Voluntary donation gap between rich and poor countries'),
          findsOneWidget,
        );
      });

      testWidgets('the World chip hides Bangladesh stories', (tester) async {
        await pumpAt(tester, width, articlesScreen(CuratedArticleRepository()));

        await tester.tap(find.widgetWithText(ChoiceChip, 'World'));
        await tester.pumpAndSettle();

        expect(
          find.text('WHO report: most blood now comes from voluntary donors'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Free blood grouping and donation drive at Dhaka University',
          ),
          findsNothing,
        );
      });

      testWidgets('Blood Banks tab groups links by region', (tester) async {
        await pumpAt(tester, width, articlesScreen(CuratedArticleRepository()));

        await tester.tap(find.text('Blood Banks'));
        await tester.pumpAndSettle();
        await capture(tester, 'articles_blood_banks_${width.toInt()}');

        expect(find.text('International'), findsOneWidget);
        expect(find.text('Badhan'), findsOneWidget);
        expect(find.text('badhan.org'), findsOneWidget);
      });

      testWidgets('Guide tab shows before and after tips', (tester) async {
        await pumpAt(tester, width, articlesScreen(CuratedArticleRepository()));

        await tester.tap(find.text('Guide'));
        await tester.pumpAndSettle();
        await capture(tester, 'articles_guide_${width.toInt()}');

        expect(find.text('Before you donate'), findsOneWidget);
        expect(find.text('After you donate'), findsOneWidget);
        expect(find.text('Drink plenty of water'), findsOneWidget);
        // Each tip also says DO or AVOID in words, not only with colour.
        expect(find.text('DO'), findsWidgets);
        expect(find.text('AVOID'), findsWidgets);
      });

      testWidgets('an error shows Try again, and the Guide still works', (
        tester,
      ) async {
        await pumpAt(
          tester,
          width,
          articlesScreen(_FailingArticleRepository()),
        );

        expect(find.text("Couldn't load the articles."), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);

        await tester.tap(find.text('Guide'));
        await tester.pumpAndSettle();

        expect(find.text('Before you donate'), findsOneWidget);
      });
    });
  }

  testWidgets('tapping a news card calls onOpen', (tester) async {
    var opened = 0;
    final article = NewsArticle(
      id: 'test',
      title: 'A test headline',
      summary: 'A test summary.',
      source: 'Test Source',
      publishedOn: DateTime(2026, 12, 1),
      url: 'https://example.com/story',
      scope: NewsScope.world,
    );

    await pumpAt(
      tester,
      360,
      Scaffold(
        body: NewsCard(article: article, onOpen: () => opened++),
      ),
    );

    expect(find.text('1 Dec 2026'), findsOneWidget);
    expect(find.text('Source: Test Source'), findsOneWidget);

    await tester.tap(find.text('A test headline'));
    expect(opened, 1);
  });
}
