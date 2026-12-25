import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daneshyar/services/school_management_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SchoolManagementStorageService', () {
    test('migrates v9 teacher and attendance data while preserving identifiers', () async {
      SharedPreferences.setMockInitialValues({
        'daneshyar_v9_teachers': jsonEncode([
          {
            'id': 'teacher-1',
            'name': 'معلم آزمایشی',
            'subject': 'ریاضی',
            'classes': 'دهم تجربی ۱',
            'phone': '',
          },
        ]),
        'daneshyar_v9_attendance': jsonEncode([
          {
            'id': 'attendance-1',
            'student': 'دانش‌آموز آزمایشی',
            'class': 'دهم تجربی ۱',
            'teacherId': 'teacher-1',
            'teacherName': 'معلم آزمایشی',
            'subject': 'ریاضی',
            'status': 'غایب',
            'date': '2026-12-01T08:00:00.000',
          },
        ]),
      });

      final service = SchoolManagementStorageService();
      await service.migrateLegacyDataIfNeeded();

      final teachers = await service.readTeachers();
      final attendance = await service.readAttendance();
      expect(teachers, hasLength(1));
      expect(teachers.single['id'], 'teacher-1');
      expect(attendance, hasLength(1));
      expect(attendance.single['teacherId'], 'teacher-1');
      expect(attendance.single['status'], 'غایب');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('daneshyar_v9_teachers'), isTrue);
      expect(prefs.getBool('daneshyar_v10_school_data_migrated'), isTrue);
    });

    test('round trips teacher and attendance records using independent keys', () async {
      SharedPreferences.setMockInitialValues({});
      final service = SchoolManagementStorageService();
      await service.saveTeachers([
        {'id': 't1', 'name': 'معلم', 'subject': 'علوم', 'classes': 'دهم'},
      ]);
      await service.saveAttendance([
        {'id': 'a1', 'student': 'دانش‌آموز', 'status': 'حاضر'},
      ]);

      expect((await service.readTeachers()).single['id'], 't1');
      expect((await service.readAttendance()).single['id'], 'a1');
    });

    test('preserves malformed stored JSON before returning an empty list', () async {
      SharedPreferences.setMockInitialValues({
        SchoolManagementStorageService.teachersKey: '{broken-json',
      });
      final service = SchoolManagementStorageService();
      expect(await service.readTeachers(), isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getKeys().any((key) => key.startsWith('daneshyar_corrupt_')),
        isTrue,
      );
    });
  });
}
