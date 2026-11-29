import 'enums.dart';

/// One blood donation in a donor's history.
///
/// From "Availability and eligibility" in docs/requirements.md: every
/// entry counts toward the donor's total donations.
class Donation {
  const Donation({
    required this.id,
    required this.donorId,
    required this.date,
    required this.source,
    this.place,
    this.note,
    this.requestId,
  });

  final String id;

  /// The AppUser id of the donor.
  final String donorId;

  /// The day of the donation (no time of day). Never in the future.
  final DateTime date;

  final DonationSource source;

  /// Optional hospital or place, e.g. "Sample Hospital".
  final String? place;

  /// Optional note from the donor.
  final String? note;

  /// The blood request it was for, when recorded through I'm Interested.
  final String? requestId;
}
