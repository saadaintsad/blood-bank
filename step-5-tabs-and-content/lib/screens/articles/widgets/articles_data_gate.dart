import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/articles_provider.dart';
import '../../../theme/spacing.dart';
import '../../../widgets/error_panel.dart';
import '../../../widgets/loading_view.dart';

/// Shows the loading and error states for the tabs that need data (News
/// and Blood Banks), and builds [builder] once the data is ready.
///
/// The Guide tab is fixed text, so it doesn't use this and always works.
class ArticlesDataGate extends StatelessWidget {
  const ArticlesDataGate({super.key, required this.builder});

  final Widget Function(BuildContext context, ArticlesProvider articles)
  builder;

  @override
  Widget build(BuildContext context) {
    final articles = context.watch<ArticlesProvider>();

    if (articles.isLoading) {
      return ListView(children: const [LoadingView()]);
    }

    final error = articles.errorMessage;
    if (error != null) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [ErrorPanel(message: error, onRetry: articles.load)],
      );
    }

    return builder(context, articles);
  }
}
