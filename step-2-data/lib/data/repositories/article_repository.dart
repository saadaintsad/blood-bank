import '../../models/blood_bank_link.dart';
import '../../models/news_article.dart';

/// Where the Articles screen gets its news stories and blood bank links.
///
/// Today the answer is a hand-picked list inside the app
/// (CuratedArticleRepository). Later a Supabase version can read an
/// `articles` table instead, and no screen has to change, the same way
/// the other repositories moved from mock to Supabase.
abstract class ArticleRepository {
  /// News stories about blood donation, newest first.
  Future<List<NewsArticle>> getNews();

  /// Links to blood banks and blood donor organisations.
  Future<List<BloodBankLink>> getBloodBankLinks();
}

/// Thrown when articles can't be loaded. [message] is safe to show.
class ArticleException implements Exception {
  const ArticleException(this.message);

  final String message;

  @override
  String toString() => 'ArticleException: $message';
}
