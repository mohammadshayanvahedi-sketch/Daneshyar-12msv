// ===== Parent-child verified link (v11) =====
//
// v10 stored only a manually typed child name/class (v8_parent_child_*),
// which was never verified against a real student account. In v11 the parent
// verifies the child's student account credentials (username + password) and
// the verified student ids are stored locally. Parent panels then show only
// the data of these verified children — read-only, never other students'.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'school_management_storage_service.dart';
import 'storage_service.dart';

class ChildSummary {
  const ChildSummary({
    required this.profile,
    required this.gradeEntries,
    required this.attendanceRecords,
  });

  final Map<String, dynamic> profile;
  final List<Map<String, dynamic>> gradeEntries;
  final List<Map<String, dynamic>> attendanceRecords;

  String get id => profile['id']?.toString() ?? '';
  String get fullName =>
      '${profile['firstName'] ?? ''} ${profile['lastName'] ?? ''}'.trim();
  String get username => profile['username']?.toString() ?? '';

  double? get gradeAverage {
    final ratios = gradeEntries
        .map((row) {
          final score = (row['score'] as num?)?.toDouble() ??
              double.tryParse((row['score'] ?? '').toString());
          final maxScore = (row['maxScore'] as num?)?.toDouble() ??
              double.tryParse((row['maxScore'] ?? '').toString()) ??
              20;
          if (score == null || maxScore <= 0) return null;
          return score / maxScore * 20;
        })
        .whereType<double>()
        .toList();
    if (ratios.isEmpty) return null;
    return ratios.reduce((a, b) => a + b) / ratios.length;
  }

  Map<String, int> get attendanceByStatus {
    final counts = <String, int>{};
    for (final row in attendanceRecords) {
      final status = (row['status'] ?? '').toString();
      counts[status] = (counts[status] ?? 0) + 1;
    }
    return counts;
  }
}

class ParentChildService {
  static const String childrenKey = 'daneshyar_v11_parent_children';

  final StorageService _storage = StorageService();
  final SchoolManagementStorageService _schoolService =
      SchoolManagementStorageService();

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  // ----- Verified child ids -----

  Future<List<String>> getVerifiedChildIds() async {
    final prefs = await _prefs;
    final raw = prefs.getString(childrenKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded.whereType<String>().toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveChildIds(List<String> ids) async {
    final prefs = await _prefs;
    final saved =
        await prefs.setString(childrenKey, jsonEncode(ids));
    if (!saved) {
      throw StateError('ذخیره اطلاعات فرزندان انجام نشد.');
    }
  }

  /// Verifies the child's student credentials and stores the link.
  /// Returns the verified profile, or null when credentials are wrong.
  Future<Map<String, dynamic>?> verifyAndLinkChild(
    String username,
    String password,
  ) async {
    final profile = await _storage.verifyStudentCredentials(
      username,
      password,
    );
    if (profile == null) return null;

    final id = profile['id']?.toString() ?? '';
    if (id.isEmpty) return null;

    final ids = await getVerifiedChildIds();
    if (!ids.contains(id)) {
      ids.add(id);
      await _saveChildIds(ids);
    }
    return profile;
  }

  Future<void> unlinkChild(String studentId) async {
    final ids = await getVerifiedChildIds();
    ids.remove(studentId);
    await _saveChildIds(ids);
  }

  // ----- Read-only child data -----

  Future<List<Map<String, dynamic>>> _readChildJsonList(
    String studentId,
    String key,
  ) async {
    final raw =
        await _storage.readStudentDataStringFor(studentId, key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Builds the read-only summary for one verified child.
  Future<ChildSummary> buildChildSummary(
    Map<String, dynamic> profile,
  ) async {
    final id = profile['id']?.toString() ?? '';
    final grades = await _readChildJsonList(id, 'grade_entries');
    final fullName =
        '${profile['firstName'] ?? ''} ${profile['lastName'] ?? ''}'
            .trim()
            .toLowerCase();

    // Attendance is stored per student NAME in the school records.
    final allAttendance = await _schoolService.readAttendance();
    final attendance = allAttendance
        .where((row) =>
            (row['student'] ?? '').toString().trim().toLowerCase() ==
            fullName)
        .toList();

    return ChildSummary(
      profile: profile,
      gradeEntries: grades,
      attendanceRecords: attendance,
    );
  }

  /// Summaries for every verified child.
  Future<List<ChildSummary>> loadChildSummaries() async {
    final ids = await getVerifiedChildIds();
    final profiles = await _storage.getStudentProfiles();
    final summaries = <ChildSummary>[];
    for (final id in ids) {
      final match = profiles.where((row) =>
          (row['id'] ?? '').toString() == id);
      if (match.isEmpty) continue;
      summaries.add(await buildChildSummary(match.first));
    }
    return summaries;
  }
}
