import 'package:flutter/material.dart';

import '../../../models/blood_bank_link.dart';
import '../../../models/enums.dart';
import '../../../theme/spacing.dart';
import '../../../widgets/section_header.dart';
import '../open_article_link.dart';
import 'articles_data_gate.dart';
import 'blood_bank_link_tile.dart';

/// The Blood Banks tab: links to blood banks and donor organisations in
/// Bangladesh, then abroad.
class BloodBanksTab extends StatelessWidget {
  const BloodBanksTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ArticlesDataGate(
      builder: (context, articles) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          children: [
            Text(
              "These are independent organisations. Reddify doesn't run "
              'them. A tap opens their website in your browser.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            ..._group(
              context,
              LinkRegion.bangladesh.label,
              articles.bangladeshLinks,
            ),
            ..._group(
              context,
              LinkRegion.international.label,
              articles.internationalLinks,
            ),
          ],
        );
      },
    );
  }

  /// A heading followed by one tile per link. Nothing if the group is empty.
  List<Widget> _group(
    BuildContext context,
    String title,
    List<BloodBankLink> links,
  ) {
    if (links.isEmpty) return const [];
    return [
      SectionHeader(title: title),
      for (final link in links) ...[
        BloodBankLinkTile(
          link: link,
          onOpen: () => openArticleLink(context, link.url),
        ),
        const SizedBox(height: AppSpacing.sm + 4),
      ],
    ];
  }
}
