import 'package:flutter/material.dart';

import '../../../models/news_article.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../utils/date_format.dart';

/// One news story: where it is about (World / Bangladesh), the date, a
/// headline, a short summary and who published it. Tapping anywhere on
/// the card opens the full story in the browser.
class NewsCard extends StatelessWidget {
  const NewsCard({super.key, required this.article, required this.onOpen});

  final NewsArticle article;

  /// Called when the card is tapped. The screen opens the link.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      // Clip so the tap ripple stays inside the rounded corners.
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppRadius.badge),
                    ),
                    child: Text(
                      article.scope.label.toUpperCase(),
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      formatDate(article.publishedOn),
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm + 4),
              Text(article.title, style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Text(article.summary, style: textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.sm + 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Source: ${article.source}',
                      style: textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Read story',
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  const Icon(
                    Icons.open_in_new,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
