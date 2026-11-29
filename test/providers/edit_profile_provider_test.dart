import 'package:bloodbank/data/mock/mock_auth_repository.dart';
import 'package:bloodbank/data/mock/mock_donor_repository.dart';
import 'package:bloodbank/data/mock/mock_store.dart';
import 'package:bloodbank/data/mock/sample_users.dart';
import 'package:bloodbank/providers/auth_provider.dart';
import 'package:bloodbank/providers/edit_profile_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// An AuthProvider logged in as the sample account with [phone].
  Future<AuthProvider> loggedInAs(String phone) async {
    final store = MockStore();
    final auth = AuthProvider(
      MockAuthRepository(store, delay: Duration.zero),
      MockDonorRepository(store, delay: Duration.zero),
    );
    await auth.logIn(phone: phone, password: samplePassword);
    return auth;
  }

  EditProfileProvider editFor(AuthProvider auth) =>
      EditProfileProvider(user: auth.currentUser!, profile: auth.donorProfile);

  test('starts with the current details', () async {
    final auth = await loggedInAs('01700000002'); // Sample Donor
    final edit = editFor(auth);

    expect(edit.isDonor, isTrue);
    expect(edit.name, 'Sample Donor');
    expect(edit.district, 'Dhaka');
    expect(edit.area, 'Badda');
    expect(edit.extraLocationDetails, '');
    expect(edit.showErrors, isFalse);
  });

  test('an empty name is an error and nothing is saved', () async {
    final auth = await loggedInAs('01700000001'); // Sample Seeker
    final edit = editFor(auth)..setName('   ');

    final saved = await edit.save(auth, textFieldsValid: true);

    expect(saved, isFalse);
    expect(edit.nameError, 'Enter your name');
    expect(edit.showErrors, isTrue);
    expect(auth.currentUser!.name, 'Sample Seeker');
  });

  test('changing the district clears the area, which is required', () async {
    final auth = await loggedInAs('01700000002');
    final edit = editFor(auth)..setDistrict('Sylhet');

    expect(edit.area, '');
    expect(edit.areaError, 'Enter your area');
    expect(await edit.save(auth, textFieldsValid: true), isFalse);
    expect(auth.donorProfile!.district, 'Dhaka'); // Not saved.
  });

  test('invalid text fields stop the save', () async {
    final auth = await loggedInAs('01700000002');
    final edit = editFor(auth);

    expect(await edit.save(auth, textFieldsValid: false), isFalse);
    expect(edit.showErrors, isTrue);
  });

  test('a seeker has no location to fill in and saves the name', () async {
    final auth = await loggedInAs('01700000001');
    final edit = editFor(auth)..setName('Renamed Seeker');

    expect(edit.isDonor, isFalse);
    expect(edit.districtError, isNull);
    expect(edit.areaError, isNull);
    expect(await edit.save(auth, textFieldsValid: true), isTrue);
    expect(auth.currentUser!.name, 'Renamed Seeker');
  });

  test('a donor saves name, district, area and extra details', () async {
    final auth = await loggedInAs('01700000002');
    final edit = editFor(auth)
      ..setName('  Sample Donor  ')
      ..setDistrict('Sylhet')
      ..setArea('Zindabazar')
      ..extraLocationDetails = 'Near the college';

    expect(await edit.save(auth, textFieldsValid: true), isTrue);
    expect(auth.currentUser!.name, 'Sample Donor'); // trimmed
    expect(auth.donorProfile!.district, 'Sylhet');
    expect(auth.donorProfile!.area, 'Zindabazar');
    expect(auth.donorProfile!.extraLocationDetails, 'Near the college');
  });
}
