import 'package:flutter/material.dart';

import '../../../models/blood_request.dart';
import '../../../models/enums.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../utils/date_format.dart';
import '../../../widgets/blood_group_badge.dart';
import '../../../widgets/message_panel.dart';
import '../../../widgets/request_status_chip.dart';
import '../../../widgets/section_header.dart';

/// The user's newest requests with their status, and "See all" for My
/// Requests.
class MyRequestsSummary extends StatelessWidget {
  const MyRequestsSummary({
    super.key,
    required this.requests,
    required this.statusOf,
    required this.onSeeAll,
    required this.onOpenRequest,
  });

  /// The few newest requests to list.
  final List<BloodRequest> requests;

  /// The status to show for a request, including Expired.
  final RequestStatus Function(BloodRequest request) statusOf;

  final VoidCallback onSeeAll;
  final ValueChanged<BloodRequest> onOpenRequest;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'My Requests',
          actionLabel: 'See all',
          onAction: onSeeAll,
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: requests.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: MessagePanel(
                    icon: Icons.bloodtype_outlined,
                    title: 'No requests yet',
                    message:
                        'When you need blood, post a request. Its status '
                        'will show here.',
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < requests.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _RequestRow(
                        request: requests[i],
                        status: statusOf(requests[i]),
                        onTap: () => onOpenRequest(requests[i]),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

/// One request: stamp, patient and date, status.
class _RequestRow extends StatelessWidget {
  const _RequestRow({
    required this.request,
    required this.status,
    required this.onTap,
  });

  final BloodRequest request;
  final RequestStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            BloodGroupBadge(
              bloodGroup: request.bloodGroup,
              size: BloodGroupBadgeSize.small,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(request.patientName, style: textTheme.titleSmall),
                  Text(
                    'Needed on ${formatDate(request.requiredDate)}',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                  RequestStatusChip(status: status),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.inkMuted),
          ],
        ),
      ),
    );
  }
}
