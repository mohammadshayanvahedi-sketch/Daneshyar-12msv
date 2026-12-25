import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daneshyar/services/offline_school_directory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async => SharedPreferences.setMockInitialValues({}));

  test('personnel code is bound to the exact username and school', () async {
    final directory = OfflineSchoolDirectory();
    await directory.createOrganizationManager(
      username: 'org-admin',
      fullName: 'مدیر مجموعه',
      code: 'ORG-123456',
    );
    expect(await directory.authenticate('organization_manager', 'org-admin', 'ORG-123456'), isNotNull);
    expect(await directory.authenticate('organization_manager', 'other-user', 'ORG-123456'), isNull);

    await directory.createSchool(
      schoolName: 'دبیرستان نمونه',
      managerName: 'مدیر مدرسه',
      username: 'school-admin',
      code: 'SCH-654321',
    );
    expect(await directory.authenticate('school_manager', 'school-admin', 'SCH-654321', schoolName: 'دبیرستان نمونه'), isNotNull);
    expect(await directory.authenticate('school_manager', 'school-admin', 'SCH-654321', schoolName: 'مدرسه دیگر'), isNull);
    expect(await directory.authenticate('school_manager', 'another-user', 'SCH-654321', schoolName: 'دبیرستان نمونه'), isNull);
  });

  test('student greeting can be changed locally', () async {
    final directory = OfflineSchoolDirectory();
    await directory.saveStudentMessages(welcome: 'سلام دانش‌آموز', motivation: 'ادامه بده');
    final messages = await directory.studentMessages();
    expect(messages['welcome'], 'سلام دانش‌آموز');
    expect(messages['motivation'], 'ادامه بده');
  });
}
