/// Rules for the "Did you successfully donate blood?" question, from the
/// "I'm Interested flow" in docs/requirements.md (walkthrough Scenes 7–8).
///
/// Like interest_rules.dart, every function takes the time as a parameter
/// instead of reading the clock, so tests can pick any moment.
library;

import '../models/donor_response.dart';
import 'eligibility.dart';
import 'interest_rules.dart';

/// How long the app waits for an answer. After this the donor goes back
/// to their previous status (visible in search, can respond again), but
/// the question stays on the Dashboard so they can still answer.
const Duration answerFallbackPeriod = Duration(hours: 24);

/// True when the question for [response] should show on the Dashboard:
/// its time has come, it isn't answered yet, and the request wasn't
/// cancelled (a cancelled request asks nothing).
bool isQuestionDue(DonorResponse response, DateTime now) {
  if (response.isAnswered) return false;
  if (response.endedEarlyAt != null) return false;
  return !now.isBefore(response.askDonatedAt);
}

/// When the 24-hour wait for an answer ends.
DateTime answerFallbackAt(DonorResponse response) =>
    response.askDonatedAt.add(answerFallbackPeriod);

/// True while the question is due and the 24 hours are still running.
/// During this time the donor is hidden from search and can't respond to
/// another request, as they may be giving blood right now.
bool isAwaitingAnswer(DonorResponse response, DateTime now) {
  return isQuestionDue(response, now) &&
      now.isBefore(answerFallbackAt(response));
}

/// True when the question is still unanswered after the 24 hours. The
/// donor is back to normal, but they can still answer.
bool isPastAnswerFallback(DonorResponse response, DateTime now) {
  return isQuestionDue(response, now) && !isAwaitingAnswer(response, now);
}

/// True while [response] keeps its donor out of search and stops them
/// responding to another request: the 3-hour window, or waiting for an
/// answer to "Did you donate?".
bool blocksDonor(DonorResponse response, DateTime now) {
  return isInHiddenWindow(response, now) || isAwaitingAnswer(response, now);
}

/// The response of [donorId] that blocks them at [now] (see [blocksDonor]),
/// or null.
DonorResponse? blockingResponseOf(
  Iterable<DonorResponse> responses,
  String donorId,
  DateTime now,
) {
  for (final response in responses) {
    if (response.donorId == donorId && blocksDonor(response, now)) {
      return response;
    }
  }
  return null;
}

/// The date the Yes date picker starts on: the request's required date,
/// or today if the donor answers before that day (a donation can't be in
/// the future).
DateTime defaultYesDonationDate(DateTime requiredDate, DateTime today) {
  final required = dateOnly(requiredDate);
  final day = dateOnly(today);
  return required.isBefore(day) ? required : day;
}
