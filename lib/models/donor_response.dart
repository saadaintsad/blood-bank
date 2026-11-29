/// A donor's "I'm Interested" on one blood request.
///
/// From the "I'm Interested flow" in docs/requirements.md. The rules that
/// use it live in utils/interest_rules.dart (3 hours hidden, one at a
/// time) and utils/donate_question_rules.dart ("Did you donate?").
class DonorResponse {
  const DonorResponse({
    required this.id,
    required this.requestId,
    required this.donorId,
    required this.tappedAt,
    required this.askDonatedAt,
    this.endedEarlyAt,
    this.answeredAt,
    this.donated,
  });

  final String id;
  final String requestId;

  /// The AppUser id of the donor who tapped.
  final String donorId;

  /// When the donor tapped "I'm Interested". Their 3 hours hidden from
  /// search start here.
  final DateTime tappedAt;

  /// When the app asks "Did you successfully donate blood?". The question
  /// shows on the Dashboard from this moment until it is answered.
  final DateTime askDonatedAt;

  /// Set when the seeker cancelled the request: the donor's 3-hour window
  /// ends at that moment instead of after 3 hours, and no question is
  /// asked. Null otherwise.
  final DateTime? endedEarlyAt;

  /// When the donor answered "Did you donate?". Null until they do.
  final DateTime? answeredAt;

  /// The answer: true for Yes, false for No, null before answering.
  final bool? donated;

  /// True once the donor has answered Yes or No.
  bool get isAnswered => answeredAt != null;

  /// A copy with some fields changed. The fields are final, so a change
  /// means a new object.
  DonorResponse copyWith({
    DateTime? askDonatedAt,
    DateTime? endedEarlyAt,
    DateTime? answeredAt,
    bool? donated,
  }) {
    return DonorResponse(
      id: id,
      requestId: requestId,
      donorId: donorId,
      tappedAt: tappedAt,
      askDonatedAt: askDonatedAt ?? this.askDonatedAt,
      endedEarlyAt: endedEarlyAt ?? this.endedEarlyAt,
      answeredAt: answeredAt ?? this.answeredAt,
      donated: donated ?? this.donated,
    );
  }
}
