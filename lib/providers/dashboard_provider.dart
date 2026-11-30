import '../data/repositories/donation_repository.dart';
import '../data/repositories/donor_repository.dart';
import '../data/repositories/interest_repository.dart';
import '../data/repositories/request_repository.dart';
import '../models/blood_request.dart';
import '../models/donate_question.dart';
import '../models/donation.dart';
import '../models/donor.dart';
import '../models/enums.dart';
import '../models/user.dart';
import '../utils/donate_question_rules.dart' as questions;
import '../utils/donation_history.dart' as history;
import '../utils/eligibility.dart';
import '../utils/request_rules.dart' as rules;
import 'safe_change_notifier.dart';

/// The state of the Dashboard ("Home screen and dashboard" in
/// docs/requirements.md).
///
/// Everyone gets their requests. Donors also get their profile, donations
/// and any "Did you donate?" questions. app.dart creates a new one each
/// time the Dashboard opens.
class DashboardProvider extends SafeChangeNotifier {
  DashboardProvider(
    this._requestRepository,
    this._donorRepository,
    this._donationRepository,
    this._interestRepository, {
    required this.user,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final RequestRepository _requestRepository;
  final DonorRepository _donorRepository;
  final DonationRepository _donationRepository;
  final InterestRepository _interestRepository;

  /// The logged-in user.
  final AppUser user;

  final DateTime Function() _clock;

  /// How many requests the My Requests card lists before "See all".
  static const int requestSummaryLength = 3;

  List<BloodRequest> _requests = const [];
  DonorProfile? _profile;
  List<Donation> _donations = const [];
  List<DonateQuestion> _questions = const [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _isSavingAvailability = false;
  String? _answeringId;

  bool get isLoading => _isLoading;

  /// Today, without the time. Donation dates can't be later.
  DateTime get today => dateOnly(_clock());

  /// Set when loading failed.
  String? get errorMessage => _errorMessage;

  /// True when the user has a donor profile. Decides the donor section or
  /// the "Become a Donor" card.
  bool get isDonor => _profile != null;

  /// The donor profile, or null for non-donors.
  DonorProfile? get profile => _profile;

  /// All the user's requests, newest first.
  List<BloodRequest> get requests => _requests;

  /// The newest few requests, for the summary card.
  List<BloodRequest> get recentRequests =>
      _requests.take(requestSummaryLength).toList();

  /// What to show for [request] now, including Expired.
  RequestStatus statusOf(BloodRequest request) =>
      rules.effectiveStatus(request, _clock());

  /// How many of the user's requests are still open.
  int get openRequestCount =>
      _requests.where((request) => rules.isLive(request, _clock())).length;

  /// The donor's status today (Yellow turns Green by itself).
  DonorStatus? get status {
    final profile = _profile;
    if (profile == null) return null;
    return currentStatus(
      profile.status,
      profile.lastDonationDate,
      profile.gender,
      _clock(),
    );
  }

  /// Days until a Yellow donor can give again, 0 otherwise.
  int get daysUntilAvailable {
    final profile = _profile;
    if (profile == null) return 0;
    return daysUntilEligible(
      profile.lastDonationDate,
      profile.gender,
      _clock(),
    );
  }

  /// True when the donor hasn't switched themselves to Not available.
  bool get isSwitchedOn => _profile?.status != DonorStatus.notAvailable;

  int get totalDonations => history.totalDonations(_donations);

  /// The newest donation date, or null for "Never donated".
  DateTime? get lastDonationDate =>
      history.latestDonationDate(_donations) ?? _profile?.lastDonationDate;

  /// Unanswered "Did you donate?" questions, oldest first.
  List<DonateQuestion> get donateQuestions => _questions;

  /// True while a question is new (less than 24 hours old) and
  /// unanswered: the donor is hidden from Find Blood until they answer.
  bool get isHiddenUntilAnswered => _questions.any(
    (question) => questions.isAwaitingAnswer(question.response, _clock()),
  );

  /// True when [question] is past its 24-hour wait. It can still be
  /// answered; the card says so.
  bool isPastFallback(DonateQuestion question) =>
      questions.isPastAnswerFallback(question.response, _clock());

  /// The date the Yes date picker starts on for [question].
  DateTime defaultYesDate(DonateQuestion question) =>
      questions.defaultYesDonationDate(
        question.request.requiredDate,
        question.response.tappedAt,
        _clock(),
      );

  /// True while the availability switch is being saved.
  bool get isSavingAvailability => _isSavingAvailability;

  /// The response id of the question being answered right now.
  String? get answeringId => _answeringId;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _loadAll();
    } catch (_) {
      _errorMessage = "Couldn't load your dashboard.";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Loads again without the full-screen spinner, e.g. after coming back
  /// from another screen. Errors are ignored: the old data stays shown.
  Future<void> refresh() async {
    try {
      await _loadAll();
    } catch (_) {
      // Keep what is on screen.
    }
    notifyListeners();
  }

  Future<void> _loadAll() async {
    _requests = await _requestRepository.getMyRequests(user.id);
    _profile = await _donorRepository.getProfile(user.id);
    await _loadDonorDetails();
  }

  Future<void> _loadDonorDetails() async {
    if (_profile == null) {
      _donations = const [];
      _questions = const [];
      return;
    }
    _donations = await _donationRepository.getDonations(user.id);
    _questions = await _interestRepository.getDonateQuestions(user.id);
  }

  /// Switches between available and Not available (Red). Returns null on
  /// success, or a message to show in a snackbar.
  Future<String?> setAvailable(bool available) async {
    _isSavingAvailability = true;
    notifyListeners();
    try {
      _profile = await _donorRepository.setAvailable(
        user.id,
        available: available,
      );
      return null;
    } on DonorException catch (error) {
      return error.message;
    } catch (_) {
      return 'Could not change your status. Please try again.';
    } finally {
      _isSavingAvailability = false;
      notifyListeners();
    }
  }

  /// Answers No. Returns null on success, or a message.
  Future<String?> answerNo(DonateQuestion question) =>
      _answer(question, donated: false);

  /// Answers Yes with the donation [date]. Returns null on success, or a
  /// message.
  Future<String?> answerYes(DonateQuestion question, DateTime date) =>
      _answer(question, donated: true, date: date);

  Future<String?> _answer(
    DonateQuestion question, {
    required bool donated,
    DateTime? date,
  }) async {
    _answeringId = question.response.id;
    notifyListeners();
    try {
      await _interestRepository.answerDonateQuestion(
        question.response.id,
        donorId: user.id,
        donated: donated,
        donationDate: date,
      );
      // Yes changes the profile and history, so load the donor part again.
      _profile = await _donorRepository.getProfile(user.id);
      await _loadDonorDetails();
      return null;
    } on InterestException catch (error) {
      return error.message;
    } catch (_) {
      return 'Could not save your answer. Please try again.';
    } finally {
      _answeringId = null;
      notifyListeners();
    }
  }
}
