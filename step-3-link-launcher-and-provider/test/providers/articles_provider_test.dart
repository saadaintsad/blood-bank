import 'package:bloodbank/data/curated/curated_article_repository.dart';
import 'package:bloodbank/data/repositories/article_repository.dart';
import 'package:bloodbank/models/blood_bank_link.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:bloodbank/models/news_article.dart';
import 'package:bloodbank/providers/articles_provider.dart';
import 'package:flutter_test/flutter_test.dart';

/// A repository that always fails, to test the error state.
class _FailingArticleRepository implements ArticleRepository {
  @override
  Future<List<NewsArticle>> getNews() async =>
      throw const ArticleException('boom');

  @override
  Future<List<BloodBankLink>> getBloodBankLinks() async =>
      throw const ArticleException('boom');
}

void main() {
  test('loads news and links', () async {
    final provider = ArticlesProvider(CuratedArticleRepository());

    await provider.load();

    expect(provider.isLoading, isFalse);
    expect(provider.errorMessage, isNull);
    expect(provider.visibleNews, isNotEmpty);
    expect(provider.bangladeshLinks, isNotEmpty);
    expect(provider.internationalLinks, isNotEmpty);
  });

  test('shows every story until a filter is chosen', () async {
    final provider = ArticlesProvider(CuratedArticleRepository());
    await provider.load();

    expect(provider.scope, isNull);
    final all = provider.visibleNews.length;

    provider.setScope(NewsScope.world);
    final world = provider.visibleNews.length;
    provider.setScope(NewsScope.national);
    final national = provider.visibleNews.length;

    expect(world + national, all);
  });

  test('a filter keeps only that scope', () async {
    final provider = ArticlesProvider(CuratedArticleRepository());
    await provider.load();

    provider.setScope(NewsScope.national);
    expect(
      provider.visibleNews.every((a) => a.scope == NewsScope.national),
      isTrue,
    );

    provider.setScope(null);
    expect(provider.scope, isNull);
  });

  test('stories are newest first', () async {
    final provider = ArticlesProvider(CuratedArticleRepository());
    await provider.load();

    final news = provider.visibleNews;
    for (var i = 1; i < news.length; i++) {
      expect(news[i - 1].publishedOn.isBefore(news[i].publishedOn), isFalse);
    }
  });

  test('setScope tells listeners only when the filter changes', () async {
    final provider = ArticlesProvider(CuratedArticleRepository());
    await provider.load();
    var calls = 0;
    provider.addListener(() => calls++);

    provider.setScope(NewsScope.world);
    provider.setScope(NewsScope.world);

    expect(calls, 1);
  });

  test('a failing repository gives an error message and no data', () async {
    final provider = ArticlesProvider(_FailingArticleRepository());

    await provider.load();

    expect(provider.isLoading, isFalse);
    expect(provider.errorMessage, "Couldn't load the articles.");
    expect(provider.visibleNews, isEmpty);
    expect(provider.bangladeshLinks, isEmpty);
  });
}
