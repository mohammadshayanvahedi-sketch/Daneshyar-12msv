// Tests for the v11 role authentication service.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daneshyar/core/constants.dart';
import 'package:daneshyar/services/role_auth_service.dart';

String toHex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Pbkdf2', () {
    test('matches the RFC 7914-style PBKDF2-HMAC-SHA256 test vector',
        () {
      // Known vector: P="password", S="salt", c=1, dkLen=32.
      final key = Pbkdf2.deriveKey('password', 'salt', 1);
      expect(
        toHex(key),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      );
    });

    test('produces a stable, length-limited hash', () {
      final a = Pbkdf2.hash('رمز-آزمایشی', 'salt-1');
      final b = Pbkdf2.hash('رمز-آزمایشی', 'salt-1');
      final c = Pbkdf2.hash('رمز-آزمایشی', 'salt-2');
      expect(a, b);
      expect(a, isNot(c));
    });
  });

  group('RoleAuthService.verify', () {
    test('accepts the legacy demo PIN once and seeds a credential', () async {
      final service = RoleAuthService();

      expect(await service.usesLegacyPassword('teacher'), isTrue);

      final result = await service.verify('teacher', '3579');
      expect(result.success, isTrue);
      expect(await service.usesLegacyPassword('teacher'), isFalse);

      // After seeding, the credential verifies independently of the
      // constants table.
      final again = await service.verify('teacher', '3579');
      expect(again.success, isTrue);
    });

    test('rejects wrong passwords and reports remaining attempts', () async {
      final service = RoleAuthService();
      final result = await service.verify('teacher', 'wrong');
      expect(result.success, isFalse);
      expect(result.remainingAttempts,
          RoleAuthService.maxAttempts - 1);
    });

    test('keeps roles independent (no shared manager code)', () async {
      final service = RoleAuthService();
      final teacher = await service.verify('teacher', '3579');
      final manager = await service.verify('organization_manager', '8642');
      expect(teacher.success, isTrue);
      expect(manager.success, isTrue);

      // Changing one role's password must not affect the other.
      await service.changePassword('teacher', '3579', 'new-teacher-pass');
      final managerAgain =
          await service.verify('organization_manager', '8642');
      expect(managerAgain.success, isTrue);
    });

    test('locks the role after max failed attempts', () async {
      final service = RoleAuthService();

      for (var i = 0; i < RoleAuthService.maxAttempts; i++) {
        final result = await service.verify('deputy', 'bad-$i');
        if (i < RoleAuthService.maxAttempts - 1) {
          expect(result.isLocked, isFalse);
        } else {
          expect(result.isLocked, isTrue);
        }
      }

      // Even the correct password is refused while locked.
      final locked = await service.verify('deputy', '4680');
      expect(locked.success, isFalse);
      expect(locked.isLocked, isTrue);
    });
  });

  group('RoleAuthService.changePassword', () {
    test('requires the current password', () async {
      final service = RoleAuthService();
      await service.verify('parent', '2468');

      final wrong = await service.changePassword(
          'parent', 'wrong-current', 'new-parent-pass');
      expect(wrong.success, isFalse);
    });

    test('enforces the minimum length and non-default rule', () async {
      final service = RoleAuthService();
      await service.verify('parent', '2468');

      final short = await service.changePassword('parent', '2468', '123');
      expect(short.success, isFalse);

      final stillDefault = await service.changePassword('parent', '2468', '5791');
      expect(stillDefault.success, isFalse);

      final ok = await service.changePassword('parent', '2468', 'new-parent-pass');
      expect(ok.success, isTrue);

      final withOld = await service.verify('parent', '2468');
      expect(withOld.success, isFalse);
      final withNew = await service.verify('parent', 'new-parent-pass');
      expect(withNew.success, isTrue);
    });
  });

  group('RoleAuthService.resetToDefault', () {
    test('only works with a valid organization manager password', () async {
      final service = RoleAuthService();
      await service.verify('school_manager', '5791');
      await service.changePassword('school_manager', '5791', 'manager-new-pass');

      final denied = await service.resetToDefault(
        targetRole: 'school_manager',
        organizationManagerPassword: 'wrong',
      );
      expect(denied.success, isFalse);
      final stillCustom = await service.verify('school_manager', 'manager-new-pass');
      expect(stillCustom.success, isTrue);

      final allowed = await service.resetToDefault(
        targetRole: 'school_manager',
        organizationManagerPassword: '8642',
      );
      expect(allowed.success, isTrue);
      final backToDefault = await service.verify('school_manager', '5791');
      expect(backToDefault.success, isTrue);
    });
  });

  group('Credential storage', () {
    test('never stores the plain password', () async {
      final service = RoleAuthService();
      await service.verify('teacher', '3579');

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(RoleAuthService.credentialsKey)!;
      expect(raw.contains('3579'), isFalse);

      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final entry = decoded['teacher'] as Map<String, dynamic>;
      expect(entry.containsKey('salt'), isTrue);
      expect(entry.containsKey('hash'), isTrue);
      expect((entry['iterations'] as int), Pbkdf2.defaultIterations);
    });

    test('legacy constant map is unchanged (source of the seed)', () {
      expect(AppConstants.demoRolePasswords['teacher'], '3579');
      expect(AppConstants.demoRolePasswords['organization_manager'], '8642');
    });
  });
}
