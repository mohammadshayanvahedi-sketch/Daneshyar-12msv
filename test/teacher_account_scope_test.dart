import 'package:flutter_test/flutter_test.dart';
import 'package:daneshyar/data/models/teacher.dart';

void main() {
  group('TeacherAccount', () {
    test('persists personnel identity, class scope and permissions', () {
      const teacher = TeacherAccount(
        id: 'teacher-1',
        name: 'سارا',
        lastName: 'احمدی',
        username: '',
        personnelCode: 'T-1042',
        phone: '09120000000',
        photoPath: '/app/teacher.jpg',
        classes: ['10 تجربی 1'],
        grades: ['10'],
        tracks: ['experimental'],
        permissions: ['tasks', 'grades', 'curriculum'],
        status: 'فعال',
      );

      final restored = TeacherAccount.fromJson(teacher.toJson());

      expect(restored.fullName, 'سارا احمدی');
      expect(restored.username, '');
      expect(restored.personnelCode, 'T-1042');
      expect(restored.copyWith(username: 'sara.ahmadi').username, 'sara.ahmadi');
      expect(restored.classes, ['10 تجربی 1']);
      expect(restored.grades, ['10']);
      expect(restored.tracks, ['experimental']);
      expect(restored.permissions, ['tasks', 'grades', 'curriculum']);
      expect(restored.isActive, isTrue);
    });

    test('loads legacy teacher rows without newer optional fields', () {
      final restored = TeacherAccount.fromJson({
        'id': 'legacy-teacher',
        'name': 'علی رضایی',
        'username': 'ali',
        'salt': 'salt',
        'passwordHash': 'hash',
      });

      expect(restored.fullName, 'علی رضایی');
      expect(restored.lastName, isEmpty);
      expect(restored.tracks, isEmpty);
      expect(restored.permissions, isEmpty);
      expect(restored.isActive, isTrue);
    });

    test('pending invitation is not an active login session', () {
      const invite = TeacherAccount(
        id: 'invite-1',
        name: 'مینا',
        lastName: 'محمدی',
        username: '',
        personnelCode: 'T-2048',
        status: 'در انتظار ثبت‌نام',
      );

      expect(invite.isPending, isTrue);
      expect(invite.isActive, isFalse);
    });
  });
}
