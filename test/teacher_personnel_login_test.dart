import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daneshyar/services/v12_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('manager-issued personnel code is claimed with a unique username', () async {
    final storage = V12StorageService();
    await storage.createTeacherInvite(
      personnelCode: 'T-9012',
      firstName: 'سارا',
      lastName: 'احمدی',
      grades: ['10'],
      tracks: ['experimental'],
      classes: ['10 تجربی 1'],
    );

    final firstLogin = await storage.authenticateTeacherByPersonnelCode(
      personnelCode: 'T-9012',
      firstName: 'سارا',
      lastName: 'احمدی',
      username: 'sara.ahmadi',
    );
    expect(firstLogin, isNotNull);
    expect(firstLogin!.username, 'sara.ahmadi');
    expect(firstLogin.isActive, isTrue);

    final repeatLogin = await storage.authenticateTeacherByPersonnelCode(
      personnelCode: 'T-9012',
      firstName: 'سارا',
      lastName: 'احمدی',
      username: 'sara.ahmadi',
    );
    expect(repeatLogin?.id, firstLogin.id);

    final wrongUsername = await storage.authenticateTeacherByPersonnelCode(
      personnelCode: 'T-9012',
      firstName: 'سارا',
      lastName: 'احمدی',
      username: 'another.user',
    );
    expect(wrongUsername, isNull);
  });

  test('duplicate usernames cannot be claimed by another teacher', () async {
    final storage = V12StorageService();
    await storage.createTeacherInvite(
      personnelCode: 'T-9013',
      firstName: 'علی',
      lastName: 'رضایی',
    );
    await storage.createTeacherInvite(
      personnelCode: 'T-9014',
      firstName: 'مینا',
      lastName: 'محمدی',
    );

    final first = await storage.authenticateTeacherByPersonnelCode(
      personnelCode: 'T-9013',
      firstName: 'علی',
      lastName: 'رضایی',
      username: 'teacher.shared',
    );
    expect(first, isNotNull);

    final second = await storage.authenticateTeacherByPersonnelCode(
      personnelCode: 'T-9014',
      firstName: 'مینا',
      lastName: 'محمدی',
      username: 'teacher.shared',
    );
    expect(second, isNull);
  });
}
