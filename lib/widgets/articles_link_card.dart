import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../utils/constants.dart';
import '../utils/contact_launcher.dart';

/// A tappable card on Home that opens the articles (tips and news) on
/// bloodbank.org.bd in a browser view inside the app.
class ArticlesLinkCard extends StatelessWidget {
  const ArticlesLinkCard({super.key, this.openLink = openWebPage});

  /// Opens a web page and returns false if it couldn't. The app uses
  /// [openWebPage]; tests pass a fake so no real browser opens.
  /// (A top-level function can be a default value because it is a
  /// compile-time constant, which keeps this constructor `const`.)
  final Future<bool> Function(Uri url) openLink;

  Future<void> _open(BuildContext context) async {
    // Read the messenger before the `await`: after waiting, this widget
    // might be gone, and its context should not be used any more.
    final messenger = ScaffoldMessenger.of(context);
    final opened = await openLink(Uri.parse(AppStrings.bloodBankArticlesUrl));
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            "Couldn't open the articles. Check your internet connection "
            'and try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      // Clips the ListTile's tap ripple to the card's rounded corners.
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        leading: const Icon(Icons.article_outlined, color: AppColors.primary),
        title: const Text('Articles from Bangladesh Blood Bank'),
        subtitle: const Text('Tips and news from bloodbank.org.bd'),
        // "Open in new" tells the user this link leaves Reddify.
        trailing: const Icon(Icons.open_in_new),
        onTap: () => _open(context),
      ),
    );
  }
}
