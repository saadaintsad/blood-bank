import 'package:flutter/material.dart';

import '../models/enums.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import 'blood_group_badge.dart';
import 'raised_card.dart';
import 'status_chip.dart';

/// Which version of the hero card to show.
enum _HeroCardKind { example, notDonor, donor }

/// The donor card in Home's hero, overlapping the crimson band.
///
/// It has three versions, one per named constructor:
/// - [HeroDonorCard.example]: logged out. A clearly labelled example.
/// - [HeroDonorCard.notDonor]: logged in, not a donor yet. Plain text
///   only: Home's Register as Donor button sits right below the card.
/// - [HeroDonorCard.donor]: the donor's real blood group and status.
///
/// It is built only from widgets (no image). When the screen opens, the
/// stamp "presses" down onto the card once, like a real rubber stamp.
class HeroDonorCard extends StatelessWidget {
  /// For visitors who aren't logged in. O− is the universal donor group,
  /// a fitting example.
  const HeroDonorCard.example({super.key})
    : _kind = _HeroCardKind.example,
      bloodGroup = 'O-',
      location = null,
      status = null,
      daysUntilAvailable = 0;

  /// For a logged-in user who hasn't registered as a donor.
  const HeroDonorCard.notDonor({super.key})
    : _kind = _HeroCardKind.notDonor,
      bloodGroup = null,
      location = null,
      status = null,
      daysUntilAvailable = 0;

  /// For a donor: their own blood group, area and status today.
  const HeroDonorCard.donor({
    super.key,
    required String this.bloodGroup,
    required String this.location,
    required DonorStatus this.status,
    this.daysUntilAvailable = 0,
  }) : _kind = _HeroCardKind.donor;

  final _HeroCardKind _kind;

  /// The stamp's blood group. Null for [HeroDonorCard.notDonor].
  final String? bloodGroup;

  /// "Area, District", donors only.
  final String? location;

  /// The donor's status today, donors only.
  final DonorStatus? status;

  /// Days left while Yellow.
  final int daysUntilAvailable;

  @override
  Widget build(BuildContext context) {
    final group = bloodGroup;

    return RaisedCard(
      child: Row(
        children: [
          if (group == null)
            const _EmptyStamp()
          else
            _StampPress(
              child: BloodGroupBadge(
                bloodGroup: group,
                size: BloodGroupBadgeSize.large,
              ),
            ),
          const SizedBox(width: AppSpacing.md + 4),
          Expanded(child: _buildText(context)),
        ],
      ),
    );
  }

  Widget _buildText(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final days = daysUntilAvailable == 1 ? '1 day' : '$daysUntilAvailable days';

    // footer is null when the card has nothing below its text.
    final (String title, String body, Widget? footer) = switch (_kind) {
      _HeroCardKind.example => (
        'Example donor card',
        'Donors get a card like this: blood group, district and '
            'availability, ready for whoever needs them.',
        const _Tag(label: 'Example'),
      ),
      _HeroCardKind.notDonor => (
        "You're not a donor yet",
        'Register below to appear in donor searches.',
        null,
      ),
      _HeroCardKind.donor => (
        'Your donor card',
        location ?? '',
        StatusChip(
          status: status!,
          // Yellow says when they can give again; the others use the
          // status's own word.
          label: status == DonorStatus.recentlyDonated
              ? 'Available in $days'
              : null,
        ),
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(body, style: textTheme.bodySmall),
        if (footer != null) ...[
          const SizedBox(height: AppSpacing.sm + 2),
          footer,
        ],
      ],
    );
  }
}

/// A stamp-sized empty box with a dashed feel, for users who have no
/// blood group stamp yet.
class _EmptyStamp extends StatelessWidget {
  const _EmptyStamp();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border.all(color: AppColors.border, width: 2),
        borderRadius: BorderRadius.circular(AppRadius.badge + 4),
      ),
      child: const Icon(
        Icons.person_add_alt_outlined,
        size: 32,
        color: AppColors.inkMuted,
      ),
    );
  }
}

/// A small outlined label, e.g. "Example". Grey, so it is never mistaken
/// for a donor status.
class _Tag extends StatelessWidget {
  const _Tag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.neutralSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: AppColors.inkMuted),
      ),
    );
  }
}

/// Plays a one-time "stamp pressed down" animation on its child.
class _StampPress extends StatelessWidget {
  const _StampPress({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Respect the system "reduce/remove animations" setting.
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    // TweenAnimationBuilder animates a value from begin to end once.
    // The stamp starts slightly larger and settles to its normal size.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1.3, end: 1.0),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 650),
      curve: Curves.easeOutExpo,
      builder: (context, scale, child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: child,
    );
  }
}
