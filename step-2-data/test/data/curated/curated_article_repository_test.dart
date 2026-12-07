import 'package:bloodbank/data/curated/curated_article_repository.dart';
import 'package:bloodbank/data/curated/curated_articles.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final repository = CuratedArticleRepository();

  test('news is newest first', () async {
    final news = await repository.getNews();

    for (var i = 1; i < news.length; i++) {
      expect(
        news[i - 1].publishedOn.isBefore(news[i].publishedOn),
        isFalse,
        reason: '${news[i - 1].id} should not be older than ${news[i].id}',
      );
    }
  });

  test('has both world and Bangladesh news', () async {
    final news = await repository.getNews();

    expect(news.where((n) => n.scope == NewsScope.world), isNotEmpty);
    expect(news.where((n) => n.scope == NewsScope.national), isNotEmpty);
  });

  test('has both Bangladesh and international blood bank links', () async {
    final links = await repository.getBloodBankLinks();

    expect(links.where((l) => l.region == LinkRegion.bangladesh), isNotEmpty);
    expect(
      links.where((l) => l.region == LinkRegion.international),
      isNotEmpty,
    );
  });

  test('every id is unique', () async {
    final news = await repository.getNews();
    final links = await repository.getBloodBankLinks();

    expect(news.map((n) => n.id).toSet().length, news.length);
    expect(links.map((l) => l.id).toSet().length, links.length);
  });

  test('every link is https and has a host', () async {
    final news = await repository.getNews();
    final links = await repository.getBloodBankLinks();

    for (final url in [...news.map((n) => n.url), ...links.map((l) => l.url)]) {
      final uri = Uri.parse(url);
      expect(uri.scheme, 'https', reason: url);
      expect(uri.host, isNotEmpty, reason: url);
    }
  });

  test('no story is dated after the day the list was updated', () async {
    final news = await repository.getNews();

    for (final article in news) {
      expect(
        article.publishedOn.isAfter(curatedArticlesUpdatedOn),
        isFalse,
        reason: article.id,
      );
    }
  });

  test('text fields are filled in', () async {
    final news = await repository.getNews();
    final links = await repository.getBloodBankLinks();

    for (final article in news) {
      expect(article.title.trim(), isNotEmpty, reason: article.id);
      expect(article.summary.trim(), isNotEmpty, reason: article.id);
      expect(article.source.trim(), isNotEmpty, reason: article.id);
    }
    for (final link in links) {
      expect(link.name.trim(), isNotEmpty, reason: link.id);
      expect(link.description.trim(), isNotEmpty, reason: link.id);
    }
  });

  test('host drops the www prefix', () async {
    final links = await repository.getBloodBankLinks();
    final redCross = links.firstWhere((l) => l.id == 'link-red-cross-us');

    expect(redCross.host, 'redcrossblood.org');
  });
}
