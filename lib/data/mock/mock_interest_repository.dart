import '../../models/donate_question.dart';
import '../../models/donor_response.dart';
import '../../models/interested_donor.dart';
import '../../utils/donate_question_rules.dart';
import '../../utils/donation_history.dart';
import '../../utils/interest_rules.dart';
import '../../utils/request_rules.dart';
import '../repositories/donation_repository.dart';
import '../repositories/donor_repository.dart';
import '../repositories/interest_repository.dart';
import '../repositories/request_repository.dart';
import 'mock_donation_repository.dart';
import 'mock_donor_repository.dart';
import 'mock_request_repository.dart';
import 'mock_store.dart';

/// Records "I'm Interested" responses in a [MockStore]. No network calls.
///
/// Responses are always mock. Requests, donor profiles and donations come
/// from [RequestRepository], [DonorRepository] and [DonationRepository]
/// instead of the store, so in Supabase mode a real donor can respond to
/// a real request and a "Yes" is saved to their real history. Leave
/// [requests], [donors] and [donations] out (as tests do) to use mocks on
/// the same store.
class MockInterestRepository implements InterestRepository {
  MockInterestRepository(
    this._store, {
    this.delay = const Duration(milliseconds: 400),
    RequestRepository? requests,
    DonorRepository? donors,
    DonationRepository? donations,
  }) : _requests =
           requests ?? MockRequestRepository(_store, delay: Duration.zero),
       _donors = donors ?? MockDonorRepository(_store, delay: Duration.zero),
       _donations =
           donations ?? MockDonationRepository(_store, delay: Duration.zero);

  final MockStore _store;
  final RequestRepository _requests;
  final DonorRepository _donors;
  final DonationRepository _donations;

  /// Pretend server delay. Tests pass Duration.zero.
  final Duration delay;

  @override
  Future<DonorResponse> expressInterest(
    String requestId, {
    required String donorId,
  }) async {
    await Future.delayed(delay);
    final now = _store.now;

    // The same checks the server will make, in order.
    final request = await _requests.getRequest(requestId);
    if (request == null || !isLive(request, now)) {
      throw const InterestException('This request is no longer open.');
    }
    if (request.ownerId == donorId) {
      throw const InterestException("You can't respond to your own request.");
    }
    final profile = await _donors.getProfile(donorId);
    if (profile == null) {
      throw const InterestException('Only donors can respond to requests.');
    }
    if (_findResponse(requestId, donorId) != null) {
      throw const InterestException(
        'You have already responded to this request.',
      );
    }
    final reason = interestBlockReason(
      profile: profile,
      patientGroup: request.bloodGroup,
      activeResponse: blockingResponseOf(
        _store.responsesById.values,
        donorId,
        now,
      ),
      now: now,
    );
    if (reason != null) throw InterestException(reason);

    final response = DonorResponse(
      id: _store.createResponseId(),
      requestId: requestId,
      donorId: donorId,
      tappedAt: now,
      askDonatedAt: donateQuestionAt(request.requiredDate, now),
    );
    _store.responsesById[response.id] = response;
    return response;
  }

  @override
  Future<DonorResponse?> getActiveResponse(String donorId) async {
    await Future.delayed(delay);
    return blockingResponseOf(_store.responsesById.values, donorId, _store.now);
  }

  @override
  Future<DonorResponse?> getResponse(
    String requestId, {
    required String donorId,
  }) async {
    await Future.delayed(delay);
    return _findResponse(requestId, donorId);
  }

  @override
  Future<List<InterestedDonor>> getInterestedDonors(
    String requestId, {
    required String viewerId,
  }) async {
    await Future.delayed(delay);

    // Only the seeker who posted the request sees who responded. Names
    // and numbers come from the store, so this lists mock donors only:
    // in Supabase mode the list stays empty until the interests step
    // moves responses to the server.
    final request = await _requests.getRequest(requestId);
    if (request == null || request.ownerId != viewerId) return const [];

    final responses =
        _store.responsesById.values
            .where((response) => response.requestId == requestId)
            .toList()
          ..sort((a, b) => a.tappedAt.compareTo(b.tappedAt));

    final donors = <InterestedDonor>[];
    for (final response in responses) {
      final user = _store.userById(response.donorId);
      final profile = _store.donorProfilesByUserId[response.donorId];
      if (user == null || profile == null) continue;
      donors.add(
        InterestedDonor(
          donorId: user.id,
          name: user.name,
          bloodGroup: profile.bloodGroup,
          area: profile.area,
          phone: user.phone,
          tappedAt: response.tappedAt,
        ),
      );
    }
    return donors;
  }

  @override
  Future<List<DonateQuestion>> getDonateQuestions(String donorId) async {
    await Future.delayed(delay);
    final now = _store.now;
    final responses =
        _store.responsesById.values
            .where(
              (response) =>
                  response.donorId == donorId && isQuestionDue(response, now),
            )
            .toList()
          ..sort((a, b) => a.askDonatedAt.compareTo(b.askDonatedAt));

    final questions = <DonateQuestion>[];
    for (final response in responses) {
      final request = await _requests.getRequest(response.requestId);
      if (request == null) continue;
      questions.add(DonateQuestion(response: response, request: request));
    }
    return questions;
  }

  @override
  Future<void> answerDonateQuestion(
    String responseId, {
    required String donorId,
    required bool donated,
    DateTime? donationDate,
  }) async {
    await Future.delayed(delay);
    final now = _store.now;

    final response = _store.responsesById[responseId];
    if (response == null || response.donorId != donorId) {
      throw const InterestException('This question was not found.');
    }
    if (response.isAnswered) {
      throw const InterestException('You have already answered this.');
    }
    if (!isQuestionDue(response, now)) {
      throw const InterestException("This question isn't open yet.");
    }
    if (donated) {
      final dateError = donationDateError(donationDate, now);
      if (dateError != null) throw InterestException(dateError);
      final request = await _requests.getRequest(response.requestId);
      try {
        await _donations.recordInterestDonation(
          donorId: donorId,
          date: donationDate!,
          // The request's hospital, so the history shows where.
          place: request?.hospital,
          requestId: response.requestId,
        );
      } on DonationException catch (error) {
        // The screens showing this question expect InterestException.
        throw InterestException(error.message);
      }
    }
    // No: nothing else changes. Tapping I'm Interested never changed the
    // saved status, so the donor simply keeps the one they had (or the
    // one they set themselves meanwhile).
    _store.responsesById[responseId] = response.copyWith(
      answeredAt: now,
      donated: donated,
    );
  }

  /// [donorId]'s response to [requestId], or null.
  DonorResponse? _findResponse(String requestId, String donorId) {
    for (final response in _store.responsesById.values) {
      if (response.requestId == requestId && response.donorId == donorId) {
        return response;
      }
    }
    return null;
  }
}
