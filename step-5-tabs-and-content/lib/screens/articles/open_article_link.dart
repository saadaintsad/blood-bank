import 'package:flutter/material.dart';

import '../../utils/link_launcher.dart';

/// Opens [url] in the browser, and shows a snackbar if that didn't work
/// (for example when the phone has no browser).
///
/// Used by the news cards and the blood bank tiles.
Future<void> openArticleLink(BuildContext context, String url) async {
  // Take the messenger before the await. The screen could be closed by
  // the time the browser returns, and a BuildContext shouldn't be used
  // after an await.
  final messenger = ScaffoldMessenger.of(context);
  final opened = await openWebLink(url);
  if (opened) return;
  messenger.showSnackBar(
    const SnackBar(
      content: Text("Couldn't open the link. Please try again later."),
    ),
  );
}
