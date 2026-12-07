import 'enums.dart';

/// A link to a blood bank, blood service or blood donor organisation,
/// shown in the Blood Banks tab of the Articles screen.
class BloodBankLink {
  const BloodBankLink({
    required this.id,
    required this.name,
    required this.description,
    required this.url,
    required this.region,
  });

  final String id;

  /// The organisation's name, e.g. "Badhan".
  final String name;

  /// One sentence about what the organisation does.
  final String description;

  /// The organisation's website. Always https.
  final String url;

  /// Bangladesh or international.
  final LinkRegion region;

  /// The site's host name (e.g. "badhan.org"), shown under the
  /// description so people can see where a tap will take them.
  String get host => Uri.parse(url).host.replaceFirst('www.', '');
}
