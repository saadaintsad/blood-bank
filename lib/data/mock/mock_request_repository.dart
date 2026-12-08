import '../../models/blood_request.dart';
import '../../models/enums.dart';
import '../../models/new_blood_request.dart';
import '../../utils/emergency_rules.dart';
import '../../utils/request_rules.dart';
import '../repositories/donor_repository.dart';
import '../repositories/request_repository.dart';
import 'mock_donor_repository.dart';
import 'mock_store.dart';

/// Posts, reads and closes blood requests in a [MockStore]. No network
/// calls.
///
/// "Is this viewer a donor?" is asked of [DonorRepository], so it also
/// works for real Supabase donors. Leave [donors] out (as tests do) to use
/// a mock on the same store.
class MockRequestRepository implements RequestRepository {
  MockRequestRepository(
    this._store, {
    this.delay = const Duration(milliseconds: 400),
    DonorRepository? donors,
  }) : _donors = donors ?? MockDonorRepository(_store, delay: Duration.zero);

  final MockStore _store;
  final DonorRepository _donors;

  /// Pretend server delay. Tests pass Duration.zero.
  final Duration delay;

  @override
  Future<List<BloodRequest>> getOpenRequests(String userId) async {
    await Future.delayed(delay);
    return _newestFirst(_store.liveRequestsOf(userId));
  }

  @override
  Future<List<BloodRequest>> getMyRequests(String userId) async {
    await Future.delayed(delay);
    final requests = _store.requestsById.values
        .where((request) => request.ownerId == userId)
        .toList();
    return _newestFirst(requests);
  }

  @override
  Future<BloodRequest?> getRequest(String requestId) async {
    await Future.delayed(delay);
    return _store.requestsById[requestId];
  }

  @override
  Future<List<BloodRequest>> getDistrictOpenRequests(
    String district, {
    required String viewerId,
  }) async {
    await Future.delayed(delay);
    final requests = _store.requestsById.values
        .where(
          (request) =>
              request.district == district &&
              request.ownerId != viewerId &&
              isLive(request, _store.now),
        )
        .toList();
    return requests..sort((a, b) => a.requiredDate.compareTo(b.requiredDate));
  }

  @override
  Future<String?> getSeekerPhone(
    String requestId, {
    required String viewerId,
  }) async {
    await Future.delayed(delay);
    // The same checks as get_seeker_phone() in the requests migration:
    // donors only, and only while the request is live.
    final request = _store.requestsById[requestId];
    if (request == null || !isLive(request, _store.now)) return null;
    if (await _donors.getProfile(viewerId) == null) return null;
    return request.contactPhone;
  }

  @override
  Future<DateTime?> getLastEmergencyAlert(String userId) async {
    await Future.delayed(delay);
    return _store.lastEmergencyAlertByUserId[userId];
  }

  @override
  Future<DateTime> sendEmergencyAlert(
    String requestId, {
    required String userId,
  }) async {
    await Future.delayed(delay);

    final request = _store.requestsById[requestId];
    if (request == null || request.ownerId != userId) {
      throw const RequestException(
        'Only the person who posted a request can send an Emergency Alert.',
      );
    }
    if (!isLive(request, _store.now)) {
      throw const RequestException('This request is already closed.');
    }
    // The server-side 15-day limit, so it holds even if the button is
    // somehow pressed while disabled.
    final daysLeft = daysUntilEmergencyAllowed(
      _store.lastEmergencyAlertByUserId[userId],
      _store.now,
    );
    if (daysLeft > 0) {
      throw RequestException(
        'You can send another Emergency Alert in '
        '${daysLeft == 1 ? '1 day' : '$daysLeft days'}.',
      );
    }

    // A real version would notify every donor in request.district with
    // alerts ON here (a Supabase Edge Function + Firebase Cloud Messaging).
    final sentAt = _store.now;
    _store.lastEmergencyAlertByUserId[userId] = sentAt;
    return sentAt;
  }

  @override
  Future<BloodRequest> createRequest(NewBloodRequest draft) async {
    await Future.delayed(delay);

    // The same checks the Supabase database makes, so the rules hold
    // even if a screen forgets to check first.
    if (_store.liveRequestsOf(draft.ownerId).length >= maxOpenRequests) {
      throw const RequestException(openRequestLimitMessage);
    }
    final dateError = requiredDateError(draft.requiredDate, _store.now);
    if (dateError != null) throw RequestException(dateError);

    // Same as check_request_hospital(): a picked hospital must be on the
    // list and in the request's district, and its listed name is stored.
    final hospitalId = draft.hospitalId;
    final hospital = hospitalId == null
        ? null
        : _store.hospitalsById[hospitalId];
    if (hospitalId != null && hospital == null) {
      throw const RequestException(hospitalNotFoundMessage);
    }
    if (hospital != null && hospital.district != draft.district) {
      throw const RequestException(hospitalWrongDistrictMessage);
    }

    final request = BloodRequest(
      id: _store.createRequestId(),
      ownerId: draft.ownerId,
      patientName: draft.patientName,
      bloodGroup: draft.bloodGroup,
      unitsNeeded: draft.unitsNeeded,
      hospital: hospital?.name ?? draft.hospital,
      hospitalId: hospital?.id,
      hospitalLatitude: hospital?.latitude,
      hospitalLongitude: hospital?.longitude,
      district: draft.district,
      requiredDate: draft.requiredDate,
      contactPhone: draft.contactPhone,
      notes: draft.notes,
      createdAt: _store.now,
      // Live straight away: no approval step.
      status: RequestStatus.open,
    );
    _store.requestsById[request.id] = request;
    return request;
  }

  @override
  Future<BloodRequest> closeRequest(
    String requestId, {
    required String userId,
    required RequestStatus status,
  }) async {
    await Future.delayed(delay);

    if (status != RequestStatus.fulfilled &&
        status != RequestStatus.cancelled) {
      throw ArgumentError(
        'A request can only be closed as Fulfilled or '
        'Cancelled, not ${status.label}.',
      );
    }
    final request = _store.requestsById[requestId];
    if (request == null || request.ownerId != userId) {
      throw const RequestException(
        'Only the person who posted a request '
        'can close it.',
      );
    }
    if (!isLive(request, _store.now)) {
      throw const RequestException('This request is already closed.');
    }

    final closed = request.copyWith(status: status);
    _store.requestsById[requestId] = closed;
    _store.applyRequestClosed(requestId, status);
    return closed;
  }

  /// Sorts by the time each request was posted, newest first.
  List<BloodRequest> _newestFirst(List<BloodRequest> requests) {
    return requests..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
}
