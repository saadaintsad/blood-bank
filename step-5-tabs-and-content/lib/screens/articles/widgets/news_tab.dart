import 'package:flutter/material.dart';

import '../../../models/enums.dart';
import '../../../providers/articles_provider.dart';
import '../../../theme/spacing.dart';
import '../../../widgets/message_panel.dart';
import '../open_article_link.dart';
import 'articles_data_gate.dart';
import 'news_card.dart';

/// The News tab: filter chips (All / World / Bangladesh) and the stories.
class NewsTab extends StatelessWidget {
  const NewsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ArticlesDataGate(
      builder: (context, articles) {
        final news = articles.visibleNews;

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          children: [
            Text(
              'Hand-picked stories about blood donation. Tap a story to read '
              "it on the publisher's website.",
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            _FilterChips(articles: articles),
            const SizedBox(height: AppSpacing.md),
            if (news.isEmpty)
              const MessagePanel(
                icon: Icons.newspaper_outlined,
                title: 'No stories here yet',
                message: 'Try another filter.',
              ),
            for (final article in news) ...[
              NewsCard(
                article: article,
                onOpen: () => openArticleLink(context, article.url),
              ),
              const SizedBox(height: AppSpacing.sm + 4),
            ],
          ],
        );
      },
    );
  }
}

/// The All / World / Bangladesh chips. A Wrap moves a chip to the next line
/// when the screen is narrow or the text is large.
class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.articles});

  final ArticlesProvider articles;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        ChoiceChip(
          label: const Text('All'),
          selected: articles.scope == null,
          onSelected: (_) => articles.setScope(null),
        ),
        for (final scope in NewsScope.values)
          ChoiceChip(
            label: Text(scope.label),
            selected: articles.scope == scope,
            onSelected: (_) => articles.setScope(scope),
          ),
      ],
    );
  }
}
