/// Rules for a donor's donation history ("Availability and eligibility" in
/// docs/requirements.md). Pure functions: the date is a parameter.
library;

import '../models/donation.dart';
import '../models/donor.dart';
import '../models/enums.dart';
import 'eligibility.dart';

/// Longest note allowed on a donation added with Add donation.
const int maxDonationNoteLength = 200;

/// A copy of [donations] with the newest first. Two donations on the same
/// day keep the order they were added in.
///
/// Dart's List.sort doesn't promise to keep equal items in order, so this
/// is a simple insertion sort instead (fine for a few dozen donations).
List<Donation> newestFirst(Iterable<Donation> donations) {
  final list = donations.toList();
  for (var i = 1; i < list.length; i++) {
    final item = list[i];
    var j = i - 1;
    // Move older entries one place right until item's spot is found.
    while (j >= 0 && list[j].date.isBefore(item.date)) {
      list[j + 1] = list[j];
      j--;
    }
    list[j + 1] = item;
  }
  return list;
}

/// Every entry counts, including the one from registration.
int totalDonations(Iterable<Donation> donations) => donations.length;

/// The newest donation date, or null when there are none.
DateTime? latestDonationDate(Iterable<Donation> donations) {
  DateTime? latest;
  for (final donation in donations) {
    if (latest == null || donation.date.isAfter(latest)) {
      latest = donation.date;
    }
  }
  return latest;
}

/// Why [date] can't be used for a donation, or null when it can.
String? donationDateError(DateTime? date, DateTime today) {
  if (date == null) return 'Choose the date you donated';
  if (dateOnly(date).isAfter(dateOnly(today))) {
    return "The date can't be in the future";
  }
  return null;
}

/// [profile] after recording a donation on [date].
///
/// - The last donation date only moves forward: an older entry added
///   later doesn't change it.
/// - Red (Not available) was set by the donor, so it stays Red. They turn
///   Yellow or Green, by the date, when they switch back on.
/// - Otherwise the status follows the date: Yellow during the waiting
///   period, Green after it.
DonorProfile profileAfterDonation(
  DonorProfile profile,
  DateTime date,
  DateTime today,
) {
  final day = dateOnly(date);
  final previous = profile.lastDonationDate;
  final latest = previous == null || day.isAfter(previous) ? day : previous;
  final status = profile.status == DonorStatus.notAvailable
      ? DonorStatus.notAvailable
      : startingStatus(latest, profile.gender, today);
  return profile.copyWith(status: status, lastDonationDate: latest);
}

/// [profile] after the donor switches availability. Off is Red. On lets
/// the last donation date decide between Yellow and Green.
DonorProfile profileWithAvailability(
  DonorProfile profile, {
  required bool available,
  required DateTime today,
}) {
  final status = available
      ? startingStatus(profile.lastDonationDate, profile.gender, today)
      : DonorStatus.notAvailable;
  return profile.copyWith(status: status);
}
