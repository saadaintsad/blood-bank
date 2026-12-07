import 'enums.dart';

/// One news story about blood donation, shown on the Articles screen.
///
/// Reddify does not copy the story. It keeps a short summary written in
/// our own words and a link to the publisher's page, so readers go to the
/// source for the full text.
class NewsArticle {
  const NewsArticle({
    required this.id,
    required this.title,
    required this.summary,
    required this.source,
    required this.publishedOn,
    required this.url,
    required this.scope,
  });

  final String id;

  /// A short headline written for Reddify (not copied from the source).
  final String title;

  /// Two or three sentences saying what the story is about.
  final String summary;

  /// The publisher's name, e.g. "Dhaka Tribune".
  final String source;

  /// The day the story was published (no time of day).
  final DateTime publishedOn;

  /// The full story on the publisher's site. Always https.
  final String url;

  /// World news or Bangladesh news.
  final NewsScope scope;
}
