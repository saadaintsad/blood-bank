import '../data/repositories/article_repository.dart';
import '../models/blood_bank_link.dart';
import '../models/enums.dart';
import '../models/news_article.dart';
import 'safe_change_notifier.dart';

/// The state of the Articles screen: the news stories, the blood bank
/// links and which news filter (All / World / Bangladesh) is chosen.
///
/// The donation guide is fixed text, so it needs no provider (see
/// screens/articles/articles_content.dart).
class ArticlesProvider extends SafeChangeNotifier {
  ArticlesProvider(this._repository);

  final ArticleRepository _repository;

  List<NewsArticle> _news = const [];
  List<BloodBankLink> _links = const [];
  NewsScope? _scope; // null means "All".
  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// The chosen filter. Null means every story.
  NewsScope? get scope => _scope;

  /// The stories that match the filter, newest first.
  List<NewsArticle> get visibleNews {
    final matching = _scope == null
        ? [..._news]
        : _news.where((article) => article.scope == _scope).toList();
    matching.sort((a, b) => b.publishedOn.compareTo(a.publishedOn));
    return matching;
  }

  /// Blood banks and organisations in Bangladesh.
  List<BloodBankLink> get bangladeshLinks =>
      _links.where((link) => link.region == LinkRegion.bangladesh).toList();

  /// Blood services and health organisations abroad.
  List<BloodBankLink> get internationalLinks =>
      _links.where((link) => link.region == LinkRegion.international).toList();

  /// Picks a filter. Pass null for All.
  void setScope(NewsScope? scope) {
    if (scope == _scope) return;
    _scope = scope;
    notifyListeners();
  }

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      // Both calls start together, so the screen waits for the slower
      // one, not for the two one after the other.
      final results = await Future.wait([
        _repository.getNews(),
        _repository.getBloodBankLinks(),
      ]);
      _news = results[0] as List<NewsArticle>;
      _links = results[1] as List<BloodBankLink>;
    } catch (_) {
      _news = const [];
      _links = const [];
      _errorMessage = "Couldn't load the articles.";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
