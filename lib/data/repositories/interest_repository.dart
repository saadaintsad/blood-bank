import '../../models/donate_question.dart';
import '../../models/donor_response.dart';
import '../../models/interested_donor.dart';

/// What the app needs for the "I'm Interested" flow.
///
/// MockInterestRepository implements it for now; a Supabase version comes
/// later.
abstract class InterestRepository {
  /// Records that donor [donorId] is interested in request [requestId].
  ///
  /// Throws [InterestException] unless the request is open, the donor is
  /// not its owner, is Green with a compatible blood group, has not
  /// already responded to it, and is not inside the 3-hour window of
  /// another response. The server will check the same rules.
  Future<DonorResponse> expressInterest(
    String requestId, {
    required String donorId,
  });

  /// [donorId]'s response that blocks them from responding now, or null:
  /// its 3-hour window is running, or its "Did you donate?" question is
  /// waiting for an answer (less than 24 hours old).
  Future<DonorResponse?> getActiveResponse(String donorId);

  /// [donorId]'s response to request [requestId], or null if they have
  /// not responded to it.
  Future<DonorResponse?> getResponse(
    String requestId, {
    required String donorId,
  });

  /// The donors interested in request [requestId], first to respond
  /// first. Only the request's owner ([viewerId]) may see them; anyone
  /// else gets an empty list.
  Future<List<InterestedDonor>> getInterestedDonors(
    String requestId, {
    required String viewerId,
  });

  /// [donorId]'s unanswered "Did you donate?" questions whose time has
  /// come, oldest first. Questions past the 24-hour wait stay in the
  /// list, so the donor can still answer them.
  Future<List<DonateQuestion>> getDonateQuestions(String donorId);

  /// Answers the question of response [responseId].
  ///
  /// Yes ([donated] true) records a donation on [donationDate], which is
  /// required and can't be in the future. No only saves the answer: the
  /// donor keeps the status they had. Throws [InterestException] if the
  /// question isn't [donorId]'s, isn't due yet or was already answered.
  Future<void> answerDonateQuestion(
    String responseId, {
    required String donorId,
    required bool donated,
    DateTime? donationDate,
  });
}

/// Thrown when "I'm Interested" fails. [message] is safe to show.
class InterestException implements Exception {
  const InterestException(this.message);

  final String message;

  @override
  String toString() => 'InterestException: $message';
}
