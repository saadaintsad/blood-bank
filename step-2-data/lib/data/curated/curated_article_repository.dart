import '../../models/blood_bank_link.dart';
import '../../models/news_article.dart';
import '../repositories/article_repository.dart';
import 'curated_articles.dart';

/// Gives the Articles screen the hand-picked stories and links in
/// curated_articles.dart.
///
/// It still returns a Future, like a real database call would, so the
/// provider and the screens are written the same way they will be when a
/// Supabase version replaces this one.
class CuratedArticleRepository implements ArticleRepository {
  CuratedArticleRepository({
    List<NewsArticle>? news,
    List<BloodBankLink>? links,
  }) : _news = news ?? curatedNews,
       _links = links ?? curatedBloodBankLinks;

  final List<NewsArticle> _news;
  final List<BloodBankLink> _links;

  @override
  Future<List<NewsArticle>> getNews() async {
    // A sorted copy, newest first. `..sort` changes the copy, not the
    // original list.
    return [..._news]..sort((a, b) => b.publishedOn.compareTo(a.publishedOn));
  }

  @override
  Future<List<BloodBankLink>> getBloodBankLinks() async => [..._links];
}
