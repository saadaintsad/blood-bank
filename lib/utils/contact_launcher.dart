/// Opens the phone's dialer, the SMS app or a web page.
library;

import 'package:url_launcher/url_launcher.dart';

/// Opens the dialer with [phone] filled in. The user still presses call,
/// so nothing happens by accident. Returns false if no app could open it
/// (for example in a desktop browser).
Future<bool> callNumber(String phone) {
  // A "tel:" link is the standard way to ask the phone to dial a number.
  return _open(Uri(scheme: 'tel', path: phone));
}

/// Opens the SMS app with a new message to [phone]. Returns false if no
/// app could open it.
Future<bool> sendSms(String phone) {
  return _open(Uri(scheme: 'sms', path: phone));
}

/// Opens [url] in a browser view inside the app (a Chrome Custom Tab on
/// Android), so the user comes back to Reddify with the back button.
/// On the web it opens a new tab. Returns false if nothing could open it.
Future<bool> openWebPage(Uri url) {
  return _open(url, mode: LaunchMode.inAppBrowserView);
}

Future<bool> _open(
  Uri uri, {
  LaunchMode mode = LaunchMode.platformDefault,
}) async {
  try {
    return await launchUrl(uri, mode: mode);
  } catch (_) {
    // launchUrl throws when nothing can handle the link.
    return false;
  }
}
