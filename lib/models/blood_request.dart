import 'enums.dart';

/// A request for blood posted by a user.
///
/// Fields from "Blood requests" in docs/requirements.md. Post Request
/// creates these (see NewBloodRequest); one sample request lives in
/// data/mock/sample_requests.dart.
class BloodRequest {
  const BloodRequest({
    required this.id,
    required this.ownerId,
    required this.patientName,
    required this.bloodGroup,
    required this.unitsNeeded,
    required this.hospital,
    required this.district,
    required this.requiredDate,
    required this.createdAt,
    this.contactPhone,
    this.notes,
    this.hospitalId,
    this.hospitalLatitude,
    this.hospitalLongitude,
    this.status = RequestStatus.open,
  });

  final String id;

  /// The AppUser who posted it. Only they can close it.
  final String ownerId;

  final String patientName;

  /// The patient's group, e.g. "B+". Donor search uses it to pre-fill.
  final String bloodGroup;

  /// Bags of blood needed.
  final int unitsNeeded;

  /// The hospital's name: from the hospital list, or typed in when the
  /// seeker chose "Other". Always filled in.
  final String hospital;

  /// The hospital on our list (models/hospital.dart), or null when the
  /// name was typed in.
  final String? hospitalId;

  /// Where the listed hospital is, for "Get directions". Null when
  /// [hospitalId] is null; directions then search for the name instead.
  final double? hospitalLatitude;
  final double? hospitalLongitude;

  final String district;

  /// The day the blood is needed (no time of day).
  final DateTime requiredDate;

  /// The seeker's number, as 01XXXXXXXXX. Only the mock data fills it
  /// in: Supabase never sends it with the request, so screens always ask
  /// RequestRepository.getSeekerPhone, which checks who is asking.
  final String? contactPhone;

  /// When it was posted. Lists show the newest first.
  final DateTime createdAt;

  final String? notes;

  /// The saved status. Screens should show `effectiveStatus()` from
  /// utils/request_rules.dart instead, which also knows about expiry.
  final RequestStatus status;

  /// A copy with a new status, e.g. after Mark Fulfilled. The fields are
  /// final, so we make a new object instead of changing this one.
  BloodRequest copyWith({RequestStatus? status}) {
    return BloodRequest(
      id: id,
      ownerId: ownerId,
      patientName: patientName,
      bloodGroup: bloodGroup,
      unitsNeeded: unitsNeeded,
      hospital: hospital,
      hospitalId: hospitalId,
      hospitalLatitude: hospitalLatitude,
      hospitalLongitude: hospitalLongitude,
      district: district,
      requiredDate: requiredDate,
      contactPhone: contactPhone,
      createdAt: createdAt,
      notes: notes,
      status: status ?? this.status,
    );
  }
}
