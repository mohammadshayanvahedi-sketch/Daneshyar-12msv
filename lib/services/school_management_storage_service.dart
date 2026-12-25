// Dedicated offline persistence for teacher directory and attendance.
// These modules intentionally keep independent storage keys.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SchoolManagementStorageService {
  static const String teachersKey = 'daneshyar_v10_teachers';
  static const String attendanceKey = 'daneshyar_v10_attendance';
  static const String _migrationKey = 'daneshyar_v10_school_data_migrated';

  Future<List<Map<String, dynamic>>> _read(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.trim().isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        await _preserveCorruptValue(prefs, key, raw);
        return [];
      }
      return decoded
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
    } catch (_) {
      // Preserve malformed data before returning an empty list. This prevents
      // a later save from silently destroying the only copy of old records.
      await _preserveCorruptValue(prefs, key, raw);
      return [];
    }
  }

  Future<void> _preserveCorruptValue(
    SharedPreferences prefs,
    String key,
    String raw,
  ) async {
    final backupKey = 'daneshyar_corrupt_$key';
    if (!prefs.containsKey(backupKey)) {
      await prefs.setString(backupKey, raw);
    }
  }

  Future<void> _write(String key, List<Map<String, dynamic>> rows) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(key, jsonEncode(rows));
    if (!saved) {
      throw StateError('ذخیره اطلاعات انجام نشد. فضای ذخیره‌سازی دستگاه را بررسی کنید.');
    }
  }

  /// Migrates both old modules together, using the same teacher identifiers.
  /// Legacy keys are intentionally retained as a recovery source.
  Future<void> migrateLegacyDataIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_migrationKey) == true) return;
    // Never copy one school's legacy records into another school's workspace.
    if ((prefs.getString('daneshyar_vip12_active_school_id') ?? '').isNotEmpty) {
      await prefs.setBool(_migrationKey, true);
      return;
    }

    var teachers = await readTeachers();
    var attendance = await readAttendance();

    if (teachers.isEmpty) {
      // Preserve the immediately previous VIP release before falling back to
      // the older generic module records.
      final v9Teachers = await readLegacyRows('daneshyar_v9_teachers');
      final oldTeachers = v9Teachers.isNotEmpty
          ? v9Teachers
          : await readLegacyRows('v5_teachers');
      teachers = oldTeachers.asMap().entries.map((entry) {
        final row = entry.value;
        final classes = (row['class'] ?? row['classes'] ?? '').toString().trim();
        return <String, dynamic>{
          'id': (row['id'] ?? 'legacy_teacher_${entry.key}_${DateTime.now().microsecondsSinceEpoch}').toString(),
          'name': (row['name'] ?? row['title'] ?? '').toString().trim(),
          'subject': (row['subject'] ?? row['extra'] ?? '').toString().trim(),
          'classes': classes,
          'phone': (row['phone'] ?? row['body'] ?? '').toString().trim(),
        };
      }).where((row) => (row['name'] as String).isNotEmpty).toList();
      if (teachers.isNotEmpty) await saveTeachers(teachers);
    }

    if (attendance.isEmpty) {
      final v9Attendance = await readLegacyRows('daneshyar_v9_attendance');
      final oldRows = v9Attendance.isNotEmpty
          ? v9Attendance
          : await readLegacyRows('v5_attendance');
      attendance = oldRows.asMap().entries.map((entry) {
        final row = entry.value;
        final oldTeacherName = (row['teacherName'] ?? row['extra'] ?? '').toString().trim();
        final matched = teachers.where(
          (teacher) => (teacher['name'] ?? '').toString() == oldTeacherName,
        );
        final teacher = matched.isEmpty ? <String, dynamic>{} : matched.first;
        final rawDate = (row['date'] ?? row['createdAt'] ?? '').toString();
        final parsedDate = DateTime.tryParse(rawDate);
        return <String, dynamic>{
          'id': (row['id'] ?? 'legacy_attendance_${entry.key}_${DateTime.now().microsecondsSinceEpoch}').toString(),
          'student': (row['student'] ?? '').toString().trim(),
          'class': (row['class'] ?? '').toString().trim(),
          'teacherId': (teacher['id'] ?? row['teacherId'] ?? '').toString(),
          'teacherName': oldTeacherName.isEmpty ? 'ثبت قدیمی' : oldTeacherName,
          'subject': (teacher['subject'] ?? row['subject'] ?? '').toString(),
          'session': (row['session'] ?? '').toString(),
          'status': _validStatus(row['status']?.toString()) ? row['status'].toString() : 'حاضر',
          'date': (parsedDate ?? DateTime.now()).toIso8601String(),
        };
      }).where((row) => (row['student'] as String).isNotEmpty).toList();
      if (attendance.isNotEmpty) await saveAttendance(attendance);
    }

    final marked = await prefs.setBool(_migrationKey, true);
    if (!marked) {
      throw StateError('ثبت وضعیت مهاجرت اطلاعات انجام نشد.');
    }
  }

  bool _validStatus(String? value) =>
      const {'حاضر', 'غایب', 'با تأخیر', 'موجه'}.contains(value);

  Future<String> _scopedKey(String base) async {
    final prefs = await SharedPreferences.getInstance();
    final schoolId = prefs.getString('daneshyar_vip12_active_school_id') ?? '';
    return schoolId.isEmpty ? base : '${base}_${schoolId}';
  }

  Future<List<Map<String, dynamic>>> readTeachers() async => _read(await _scopedKey(teachersKey));
  Future<List<Map<String, dynamic>>> readAttendance() async => _read(await _scopedKey(attendanceKey));
  Future<List<Map<String, dynamic>>> readLegacyRows(String key) => _read(key);

  Future<void> saveTeachers(List<Map<String, dynamic>> rows) async =>
      _write(await _scopedKey(teachersKey), rows);

  Future<void> saveAttendance(List<Map<String, dynamic>> rows) async =>
      _write(await _scopedKey(attendanceKey), rows);
}
