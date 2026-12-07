/// Opens a web page in the phone's browser (for news stories and blood
/// bank websites on the Articles screen).
library;

import 'package:url_launcher/url_launcher.dart';

/// True when [url] is a normal secure web address (https with a host).
///
/// Articles only ever link to https pages. Checking first means a typo in
/// the data (or a strange link from a future database) can't open
/// anything else, such as a file or another app.
bool isWebLink(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  return uri.scheme == 'https' && uri.host.isNotEmpty;
}

/// Opens [url] in the browser. Returns false if it isn't an https link or
/// nothing could open it.
Future<bool> openWebLink(String url) async {
  if (!isWebLink(url)) return false;
  try {
    // externalApplication = the phone's own browser, not a page inside
    // Reddify, so the reader gets the publisher's real site.
    return await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    // launchUrl throws when nothing can handle the link.
    return false;
  }
}
