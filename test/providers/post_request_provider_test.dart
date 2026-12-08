import 'package:bloodbank/data/mock/mock_hospital_repository.dart';
import 'package:bloodbank/data/mock/mock_request_repository.dart';
import 'package:bloodbank/data/repositories/hospital_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/models/enums.dart';
import 'package:bloodbank/models/hospital.dart';
import 'package:bloodbank/models/user.dart';
import 'package:bloodbank/providers/post_request_provider.dart';
import 'package:bloodbank/utils/request_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 11, 28);
  const seeker = AppUser(
    id: 'user-1',
    name: 'Sample Seeker',
    phone: '01700000001',
  );

  late MockStore store;
  late MockRequestRepository repository;

  setUp(() {
    store = MockStore(today: today);
    repository = MockRequestRepository(store, delay: Duration.zero);
  });

  PostRequestProvider createProvider({HospitalRepository? hospitals}) {
    return PostRequestProvider(
      repository,
      owner: seeker,
      hospitals:
          hospitals ?? MockHospitalRepository(store, delay: Duration.zero),
      clock: () => today,
    );
  }

  /// Fills every required answer with valid values. The hospital is
  /// typed in ("Other").
  Future<void> fillIn(PostRequestProvider post) async {
    post.patientName = '  Test Patient ';
    post.hospital = 'Test Hospital';
    post.setBloodGroup('O-');
    await post.setDistrict('Dhaka');
    post.chooseOtherHospital();
    post.setRequiredDate(DateTime(2026, 11, 29));
  }

  test('starts with the user\'s own number and 1 unit', () {
    final post = createProvider();
    expect(post.contactPhone, '01700000001');
    expect(post.units, 1);
  });

  test('units stay between the limits', () {
    final post = createProvider();
    post.changeUnits(-1);
    expect(post.units, minUnits);
    for (var i = 0; i < 20; i++) {
      post.changeUnits(1);
    }
    expect(post.units, maxUnits);
  });

  test('missing pickers stop the submit and show errors', () async {
    final post = createProvider();

    final request = await post.submit(textFieldsValid: true);

    expect(request, isNull);
    expect(post.showErrors, isTrue);
    expect(post.bloodGroupError, isNotNull);
    expect(post.districtError, isNotNull);
    expect(post.requiredDateErrorText, isNotNull);
    expect(store.hasOpenRequest('user-1'), isFalse);
  });

  test('a past required date is an error', () {
    final post = createProvider();
    post.setRequiredDate(DateTime(2026, 11, 27));
    expect(
      post.requiredDateErrorText,
      "The required date can't be in the past",
    );
  });

  test('a valid form posts an Open request with a normalized number', () async {
    final post = createProvider();
    await fillIn(post);
    post.contactPhone = '+880 1711-222333';
    post.notes = '   ';

    final request = await post.submit(textFieldsValid: true);

    expect(request, isNotNull);
    expect(request!.status, RequestStatus.open);
    expect(request.patientName, 'Test Patient');
    expect(request.contactPhone, '01711222333');
    expect(request.notes, isNull);
    expect(store.hasOpenRequest('user-1'), isTrue);
  });

  test('load() spots the 3-request limit before the form is filled', () async {
    for (var i = 0; i < maxOpenRequests; i++) {
      final post = createProvider();
      await fillIn(post);
      await post.submit(textFieldsValid: true);
    }

    final post = createProvider();
    await post.load();

    expect(post.limitReached, isTrue);
  });

  test('a refused submit shows the limit message', () async {
    final first = createProvider();
    await first.load(); // Opened while there was still room.
    for (var i = 0; i < maxOpenRequests; i++) {
      final other = createProvider();
      await fillIn(other);
      await other.submit(textFieldsValid: true);
    }

    await fillIn(first);
    final request = await first.submit(textFieldsValid: true);

    expect(request, isNull);
    expect(first.errorMessage, openRequestLimitMessage);
    expect(first.limitReached, isTrue);
  });

  group('hospital', () {
    test('no district: no list, no hospital error yet', () {
      final post = createProvider();
      expect(post.showsHospitalList, isFalse);
      expect(post.needsTypedHospital, isFalse);
      expect(post.hospitalError, isNull);
    });

    test('a district with hospitals shows the list, sorted by name', () async {
      final post = createProvider();
      await post.setDistrict('Dhaka');

      expect(post.showsHospitalList, isTrue);
      expect(post.needsTypedHospital, isFalse);
      final names = post.hospitalChoices.map((h) => h.name).toList();
      expect(names, hasLength(5));
      expect(names.first, "Sample Children's Hospital");
    });

    test('a district without hospitals asks for the name', () async {
      final post = createProvider();
      await post.setDistrict('Khulna');

      expect(post.showsHospitalList, isFalse);
      expect(post.needsTypedHospital, isTrue);
      expect(post.hospitalError, isNull);
    });

    test('nothing picked from the list stops the submit', () async {
      final post = createProvider();
      await fillIn(post);
      post.selectHospital(post.hospitalChoices.first);
      await post.setDistrict('Chattogram');
      await post.setDistrict('Dhaka'); // Back: the old choice is gone.

      expect(post.selectedHospital, isNull);
      expect(post.isOtherHospital, isFalse);
      final request = await post.submit(textFieldsValid: true);
      expect(request, isNull);
      expect(post.hospitalError, isNotNull);
    });

    test('a picked hospital sends its id and listed name', () async {
      final post = createProvider();
      await fillIn(post);
      post.hospital = 'typed text that should be ignored';
      final picked = post.hospitalChoices.firstWhere(
        (h) => h.id == 'sample-hospital-2',
      );
      post.selectHospital(picked);

      final request = await post.submit(textFieldsValid: true);

      expect(request!.hospitalId, 'sample-hospital-2');
      expect(request.hospital, 'Sample Medical College Hospital');
      expect(request.hospitalLatitude, picked.latitude);
    });

    test('Other keeps the typed name and no id', () async {
      final post = createProvider();
      await fillIn(post);
      post.hospital = '  Typed Hospital ';

      final request = await post.submit(textFieldsValid: true);

      expect(request!.hospitalId, isNull);
      expect(request.hospital, 'Typed Hospital');
      expect(request.hospitalLatitude, isNull);
    });

    test('a failed load falls back to typing the name', () async {
      final post = createProvider(hospitals: _FailingHospitals());
      await post.setDistrict('Dhaka');

      expect(post.hospitalsFailed, isTrue);
      expect(post.isLoadingHospitals, isFalse);
      expect(post.needsTypedHospital, isTrue);
      expect(post.hospitalError, isNull);
    });
  });
}

/// A hospital list that can't be loaded (e.g. no internet).
class _FailingHospitals implements HospitalRepository {
  @override
  Future<List<Hospital>> getHospitals(String district) async {
    throw const HospitalException('No connection');
  }
}
