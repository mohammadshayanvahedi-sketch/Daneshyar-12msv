// Tests for the v11 verified parent-child link.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daneshyar/services/parent_child_service.dart';
import 'package:daneshyar/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storage;
  late ParentChildService service;
  late Map<String, dynamic> child;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    storage = StorageService();
    service = ParentChildService();
    child = await storage.createStudentProfile(
      firstName: 'سارا',
      lastName: 'محمدی',
      username: 'sara',
      password: 'sara-pass-1',
    );
  });

  group('verifyAndLinkChild', () {
    test('rejects wrong credentials and stores nothing', () async {
      final result =
          await service.verifyAndLinkChild('sara', 'wrong-pass');
      expect(result, isNull);
      expect(await service.getVerifiedChildIds(), isEmpty);
    });

    test('links a real student account with valid credentials', () async {
      final result = await service.verifyAndLinkChild('sara', 'sara-pass-1');
      expect(result, isNotNull);
      expect(result!['id'], child['id']);
      expect(await service.getVerifiedChildIds(), [child['id']]);
    });

    test('verification never switches the active student account',
        () async {
      // Creating a profile sets it active; add a second account and keep
      // the second one active while verifying (and linking) the first.
      final second = await storage.createStudentProfile(
        firstName: 'کیان',
        lastName: 'رضایی',
        username: 'kian',
        password: 'kian-pass-1',
      );
      expect(await storage.getActiveStudentId(), second['id']);

      await service.verifyAndLinkChild('sara', 'sara-pass-1');
      expect(await storage.getActiveStudentId(), second['id']);
    });

    test('is idempotent: linking twice keeps a single id', () async {
      await service.verifyAndLinkChild('sara', 'sara-pass-1');
      await service.verifyAndLinkChild('sara', 'sara-pass-1');
      expect(await service.getVerifiedChildIds().then((ids) => ids.length), 1);
    });

    test('cannot link a non-existent username', () async {
      final result =
          await service.verifyAndLinkChild('nobody', 'sara-pass-1');
      expect(result, isNull);
    });
  });

  group('loadChildSummaries', () {
    test('returns grades and attendance only for the verified child',
        () async {
      await service.verifyAndLinkChild('sara', 'sara-pass-1');

      // Simulate the child's own grade book (written per student id).
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'student_${child['id']}_grade_entries',
        jsonEncode([
          {
            'id': 'g1',
            'title': 'آزمون فصل ۱',
            'subjectId': 'biology',
            'score': 18,
            'maxScore': 20,
            'date': DateTime.now().toIso8601String(),
          },
          {
            'id': 'g2',
            'title': 'فعالیت کلاسی',
            'subjectId': 'math',
            'score': 10,
            'maxScore': 20,
            'date': DateTime.now().toIso8601String(),
          },
        ]),
      );

      // Simulate school attendance records (stored per student name).
      await prefs.setString('daneshyar_v10_attendance', jsonEncode([
        {
          'id': 'a1',
          'student': 'سارا محمدی',
          'class': 'دهم تجربی ۱',
          'status': 'حاضر',
          'date': '2026-12-10T08:00:00.000',
        },
        {
          'id': 'a2',
          'student': 'سارا محمدی',
          'class': 'دهم تجربی ۱',
          'status': 'غایب',
          'date': '2026-12-11T08:00:00.000',
        },
        {
          'id': 'a3',
          'student': 'دانش‌آموز دیگر',
          'class': 'دهم تجربی ۱',
          'status': 'غایب',
          'date': '2026-12-11T08:00:00.000',
        },
      ]));

      final summaries = await service.loadChildSummaries();
      expect(summaries.length, 1);

      final summary = summaries.first;
      expect(summary.fullName, 'سارا محمدی');
      expect(summary.gradeEntries.length, 2);
      // (18/20*20 + 10/20*20) / 2 = 14
      expect(summary.gradeAverage!.toStringAsFixed(2), '14.00');
      expect(summary.attendanceRecords.length, 2);
      expect(summary.attendanceByStatus['حاضر'], 1);
      expect(summary.attendanceByStatus['غایب'], 1);
    });

    test('excludes unverified children from the summaries', () async {
      // Create a second student and DO NOT link them.
      await storage.createStudentProfile(
        firstName: 'علی',
        lastName: 'کریمی',
        username: 'ali',
        password: 'ali-pass-1',
      );
      await service.verifyAndLinkChild('sara', 'sara-pass-1');

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'student_${child['id']}_grade_entries',
        jsonEncode([
          {'id': 'g1', 'title': 'آزمون', 'subjectId': 'math', 'score': 20, 'maxScore': 20},
        ]),
      );

      final summaries = await service.loadChildSummaries();
      expect(summaries.length, 1);
      expect(summaries.first.fullName, 'سارا محمدی');
    });
  });

  group('unlinkChild', () {
    test('removes the verified link but keeps the student account', () async {
      await service.verifyAndLinkChild('sara', 'sara-pass-1');
      await service.unlinkChild(child['id'] as String);

      expect(await service.getVerifiedChildIds(), isEmpty);
      expect(await service.loadChildSummaries(), isEmpty);

      // The student profile itself must survive.
      final profiles = await storage.getStudentProfiles();
      expect(profiles.where((p) => p['id'] == child['id']).length, 1);
    });
  });
}
