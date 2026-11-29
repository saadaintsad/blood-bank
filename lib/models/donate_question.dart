import 'blood_request.dart';
import 'donor_response.dart';

/// A "Did you successfully donate blood?" question waiting on the
/// Dashboard: the donor's response plus the request it was about, so the
/// card can say which request it means.
class DonateQuestion {
  const DonateQuestion({required this.response, required this.request});

  final DonorResponse response;
  final BloodRequest request;
}
