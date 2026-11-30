import 'package:bloodbank/models/donor_response.dart';
import 'package:bloodbank/utils/donate_question_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Tapped at 10 AM on 28 Nov; the question is asked at 8 PM on 29 Nov
  // (the required date), so the 24 hours end at 8 PM on 30 Nov.
  final tappedAt = DateTime(2026, 11, 28, 10);
  final askAt = DateTime(2026, 11, 29, 20);
  final response = DonorResponse(
    id: 'response-1',
    requestId: 'request-1',
    donorId: 'donor-1',
    tappedAt: tappedAt,
    askDonatedAt: askAt,
  );

  group('isQuestionDue', () {
    test('not due before the question time', () {
      expect(isQuestionDue(response, DateTime(2026, 11, 29, 19, 59)), isFalse);
    });

    test('due exactly at the question time', () {
      expect(isQuestionDue(response, askAt), isTrue);
    });

    test('still due long after the 24 hours (can still answer)', () {
      expect(isQuestionDue(response, DateTime(2026, 12, 10)), isTrue);
    });

    test('an answered question is no longer due', () {
      final answered = response.copyWith(
        answeredAt: DateTime(2026, 11, 29, 21),
        donated: false,
      );
      expect(isQuestionDue(answered, DateTime(2026, 11, 29, 22)), isFalse);
    });

    test('a cancelled request asks nothing', () {
      final cancelled = response.copyWith(
        endedEarlyAt: DateTime(2026, 11, 28, 11),
      );
      expect(isQuestionDue(cancelled, askAt), isFalse);
    });
  });

  group('24-hour fallback', () {
    test('the wait ends 24 hours after the question', () {
      expect(answerFallbackAt(response), DateTime(2026, 11, 30, 20));
    });

    test('awaiting an answer until just before the 24 hours', () {
      final justBefore = DateTime(2026, 11, 30, 19, 59);
      expect(isAwaitingAnswer(response, justBefore), isTrue);
      expect(isPastAnswerFallback(response, justBefore), isFalse);
    });

    test('at 24 hours the donor is back to normal, question still open', () {
      final atFallback = DateTime(2026, 11, 30, 20);
      expect(isAwaitingAnswer(response, atFallback), isFalse);
      expect(isPastAnswerFallback(response, atFallback), isTrue);
      expect(isQuestionDue(response, atFallback), isTrue);
    });

    test('not awaiting before the question is asked', () {
      expect(isAwaitingAnswer(response, DateTime(2026, 11, 29, 12)), isFalse);
    });
  });

  group('blocksDonor', () {
    test('blocks during the 3-hour window', () {
      expect(blocksDonor(response, DateTime(2026, 11, 28, 12)), isTrue);
    });

    test('free between the 3 hours and the question', () {
      expect(blocksDonor(response, DateTime(2026, 11, 29, 9)), isFalse);
    });

    test('blocks while the question awaits an answer', () {
      expect(blocksDonor(response, DateTime(2026, 11, 30, 9)), isTrue);
    });

    test('free again after the 24 hours', () {
      expect(blocksDonor(response, DateTime(2026, 11, 30, 20)), isFalse);
    });

    test('free once answered', () {
      final answered = response.copyWith(
        answeredAt: DateTime(2026, 11, 29, 21),
        donated: false,
      );
      expect(blocksDonor(answered, DateTime(2026, 11, 29, 22)), isFalse);
    });

    test('blockingResponseOf finds only that donor\'s blocking response', () {
      final now = DateTime(2026, 11, 30, 9);
      expect(blockingResponseOf([response], 'donor-1', now), response);
      expect(blockingResponseOf([response], 'donor-2', now), isNull);
    });
  });

  group('defaultYesDonationDate', () {
    // Tapped well before the required date, as most donors do.
    final earlyTap = DateTime(2026, 11, 28, 10);

    test('answering after the required date starts on the required date', () {
      expect(
        defaultYesDonationDate(
          DateTime(2026, 11, 29),
          earlyTap,
          DateTime(2026, 12, 2),
        ),
        DateTime(2026, 11, 29),
      );
    });

    test('answering before the required date starts on today', () {
      // Fulfilled early: the donor gave blood a day before it was needed.
      expect(
        defaultYesDonationDate(
          DateTime(2026, 11, 30),
          earlyTap,
          DateTime(2026, 11, 29, 15),
        ),
        DateTime(2026, 11, 29),
      );
    });

    test('on the required date itself it is that day, without a time', () {
      expect(
        defaultYesDonationDate(
          DateTime(2026, 11, 29),
          earlyTap,
          DateTime(2026, 11, 29, 21),
        ),
        DateTime(2026, 11, 29),
      );
    });

    test('a tap after the required date starts on the tap day', () {
      // Needed on 29 Nov, still open on 30 Nov, tapped then.
      expect(
        defaultYesDonationDate(
          DateTime(2026, 11, 29),
          DateTime(2026, 11, 30, 9),
          DateTime(2026, 12, 1, 8),
        ),
        DateTime(2026, 11, 30),
      );
    });
  });

  group('interestDonationDateError', () {
    final today = DateTime(2026, 11, 30, 12);

    test('a date is required', () {
      expect(
        interestDonationDateError(null, tappedAt: tappedAt, today: today),
        'Choose the date you donated',
      );
    });

    test('not in the future', () {
      expect(
        interestDonationDateError(
          DateTime(2026, 12, 1),
          tappedAt: tappedAt,
          today: today,
        ),
        "The date can't be in the future",
      );
    });

    test('not before the day of the tap', () {
      expect(
        interestDonationDateError(
          DateTime(2026, 11, 27),
          tappedAt: tappedAt,
          today: today,
        ),
        "The date can't be before the day you tapped I'm Interested.",
      );
    });

    test('the tap day itself and later days are fine', () {
      // Tapped at 10 AM on 28 Nov: 28 Nov counts, whatever the time.
      expect(
        interestDonationDateError(
          DateTime(2026, 11, 28),
          tappedAt: tappedAt,
          today: today,
        ),
        isNull,
      );
      expect(
        interestDonationDateError(
          DateTime(2026, 11, 30),
          tappedAt: tappedAt,
          today: today,
        ),
        isNull,
      );
    });
  });
}
