import 'package:flutter/material.dart';

import '../../../models/blood_bank_link.dart';
import '../../../models/enums.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';

/// One blood bank or organisation: its name, a sentence about it and the
/// website's address. Tapping the tile opens the website in the browser.
class BloodBankLinkTile extends StatelessWidget {
  const BloodBankLinkTile({
    super.key,
    required this.link,
    required this.onOpen,
  });

  final BloodBankLink link;

  /// Called when the tile is tapped. The screen opens the link.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isBangladesh = link.region == LinkRegion.bangladesh;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.badge),
                ),
                child: Icon(
                  isBangladesh ? Icons.local_hospital_outlined : Icons.public,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(link.name, style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(link.description, style: textTheme.bodyMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        const Icon(
                          Icons.link,
                          size: 16,
                          color: AppColors.inkMuted,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            link.host,
                            style: textTheme.bodySmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Icon(Icons.open_in_new, size: 20, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
