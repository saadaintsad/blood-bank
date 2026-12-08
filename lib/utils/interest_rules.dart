/// Rules for the "I'm Interested" flow in docs/requirements.md.
///
/// Like eligibility.dart, every function takes the time as a parameter
/// instead of reading the clock, so tests can pick any moment.
library;

import '../models/donor.dart';
import '../models/donor_response.dart';
import '../models/enums.dart';
import 'blood_compatibility.dart';
import 'date_format.dart';
import 'eligibility.dart';

/// How long a donor stays hidden from search after tapping, and how long
/// they can't respond to another request. Also interest_hidden_hours in
/// app_settings (Supabase): change both.
const Duration interestHiddenPeriod = Duration(hours: 3);

/// The hour (24-hour clock) of the evening question on the required date.
/// Also donate_question_hour in app_settings (Supabase): change both.
const int donateQuestionHour = 20; // 8 PM

/// When the donor's hidden window ends: 3 hours after the tap, or earlier
/// if the seeker cancelled the request.
DateTime hiddenUntil(DonorResponse response) {
  final normalEnd = response.tappedAt.add(interestHiddenPeriod);
  final endedEarly = response.endedEarlyAt;
  if (endedEarly != null && endedEarly.isBefore(normalEnd)) return endedEarly;
  return normalEnd;
}

/// True while the donor is hidden from search because of [response].
/// Answering "Did you donate?" (Yes or No) ends the window at once: No
/// returns the donor to their previous status, Yes makes them Yellow.
/// Same as response_blocks_donor() in Supabase.
bool isInHiddenWindow(DonorResponse response, DateTime now) {
  return !response.isAnswered &&
      !now.isBefore(response.tappedAt) &&
      now.isBefore(hiddenUntil(response));
}

/// The response of [donorId] whose hidden window is running at [now], or
/// null. There is at most one, because a donor can't respond to a second
/// request during the window.
DonorResponse? activeResponseOf(
  Iterable<DonorResponse> responses,
  String donorId,
  DateTime now,
) {
  for (final response in responses) {
    if (response.donorId == donorId && isInHiddenWindow(response, now)) {
      return response;
    }
  }
  return null;
}

/// When to ask "Did you successfully donate blood?": 8 PM on the
/// request's required date, or 3 hours after the tap if that is later.
DateTime donateQuestionAt(DateTime requiredDate, DateTime tappedAt) {
  final evening = DateTime(
    requiredDate.year,
    requiredDate.month,
    requiredDate.day,
    donateQuestionHour,
  );
  final afterWindow = tappedAt.add(interestHiddenPeriod);
  return afterWindow.isAfter(evening) ? afterWindow : evening;
}

/// Why [profile] can't tap "I'm Interested" on a request for a
/// [patientGroup] patient, or null when they can.
///
/// Only Green donors whose group can give to the patient may respond
/// (agreed 28 Nov 2026). [activeResponse] is the donor's response that
/// blocks them right now, if any: its 3-hour window is running, or its
/// "Did you donate?" is waiting for an answer (see blockingResponseOf in
/// utils/donate_question_rules.dart). [now] is used for the Yellow
/// countdown.
String? interestBlockReason({
  required DonorProfile profile,
  required String patientGroup,
  required DonorResponse? activeResponse,
  required DateTime now,
}) {
  final status = currentStatus(
    profile.status,
    profile.lastDonationDate,
    profile.gender,
    now,
  );
  if (status == DonorStatus.notAvailable) {
    return "You're set to Not available. Change your status to respond.";
  }
  if (status == DonorStatus.recentlyDonated) {
    final days = daysUntilEligible(
      profile.lastDonationDate,
      profile.gender,
      now,
    );
    return 'You can donate again in ${days == 1 ? '1 day' : '$days days'}.';
  }
  if (!canDonateTo(profile.bloodGroup, patientGroup)) {
    // A real minus sign (−) matches how the blood group stamps show it.
    String shown(String group) => group.replaceAll('-', '−');
    return "Your blood group (${shown(profile.bloodGroup)}) can't be given "
        'to this patient (${shown(patientGroup)}).';
  }
  if (activeResponse != null) {
    if (isInHiddenWindow(activeResponse, now)) {
      return 'You responded to another request. You can respond again at '
          '${formatTime(hiddenUntil(activeResponse))}.';
    }
    // Past the 3 hours, so the response blocks because "Did you donate?"
    // is waiting for an answer (utils/donate_question_rules.dart).
    return 'Answer "Did you donate?" on your Dashboard first.';
  }
  return null;
}
