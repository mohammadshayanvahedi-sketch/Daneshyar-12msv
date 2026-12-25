import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daneshyar/services/v12_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('deputy has a separate personnel-code account and unique username', () async {
    final storage = V12StorageService();
    final invite = await storage.createDeputyInvite(
      personnelCode: 'D-4001',
      firstName: 'مینا',
      lastName: 'رضایی',
      classes: ['10 تجربی 1'],
      permissions: ['attendance', 'students'],
    );

    expect(invite.isPending, isTrue);
    final firstLogin = await storage.authenticateDeputyByPersonnelCode(
      personnelCode: 'D-4001',
      firstName: 'مینا',
      lastName: 'رضایی',
      username: 'mina.deputy',
    );
    expect(firstLogin, isNotNull);
    expect(firstLogin!.isActive, isTrue);
    expect(firstLogin.username, 'mina.deputy');
    expect(firstLogin.permissions, contains('attendance'));

    final repeatLogin = await storage.authenticateDeputyByPersonnelCode(
      personnelCode: 'D-4001',
      firstName: 'مینا',
      lastName: 'رضایی',
      username: 'mina.deputy',
    );
    expect(repeatLogin?.id, invite.id);

    final wrongUsername = await storage.authenticateDeputyByPersonnelCode(
      personnelCode: 'D-4001',
      firstName: 'مینا',
      lastName: 'رضایی',
      username: 'another.deputy',
    );
    expect(wrongUsername, isNull);
  });

  test('deputy accounts are stored separately and can be disabled', () async {
    final storage = V12StorageService();
    await storage.createDeputyInvite(
      personnelCode: 'D-4002',
      firstName: 'علی',
      lastName: 'احمدی',
    );
    final rows = await storage.readDeputies();
    expect(rows, hasLength(1));
    expect(rows.single.personnelCode, 'D-4002');
    await storage.saveDeputies([rows.single.copyWith(status: 'غیرفعال')]);

    final login = await storage.authenticateDeputyByPersonnelCode(
      personnelCode: 'D-4002',
      firstName: 'علی',
      lastName: 'احمدی',
      username: 'ali.deputy',
    );
    expect(login, isNull);
  });
}
