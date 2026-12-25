
// ===== Storage service: lightweight persistence using shared_preferences =====

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../data/models/task.dart';
import '../data/models/planner.dart';
import '../data/models/flashcard.dart';
import '../data/models/app_notification.dart';
import '../data/models/learning_content.dart';
import '../data/models/exam.dart';

class StorageService {
  SharedPreferences? _prefs;

  Future<SharedPreferences> get _p async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // ===== Student-specific storage keys =====

  Future<String> _studentKey(String key) async {
    final id = (await _p).getString('active_student_id');

    if (id == null || id.isEmpty) {
      return key;
    }

    return 'student_${id}_$key';
  }

  // ===== Preference migration =====

  Future<void> _copyPreference(
    SharedPreferences prefs,
    String from,
    String to,
  ) async {
    if (!prefs.containsKey(from)) return;

    final value = prefs.get(from);

    if (value is String) {
      await prefs.setString(to, value);
    } else if (value is int) {
      await prefs.setInt(to, value);
    } else if (value is double) {
      await prefs.setDouble(to, value);
    } else if (value is bool) {
      await prefs.setBool(to, value);
    } else if (value is List<String>) {
      await prefs.setStringList(to, value);
    }
  }

  // ===== Student profiles =====

  Future<List<Map<String, dynamic>>> getStudentProfiles() async {
    final raw = (await _p).getString('student_profiles');

    if (raw == null || raw.isEmpty) {
      return [];
    }

    try {
      final value = jsonDecode(raw);

      if (value is! List) return [];

      return value
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<String?> getActiveStudentId() async {
    return (await _p).getString('active_student_id');
  }

  Future<void> setActiveStudentId(String? id) async {
    final p = await _p;

    if (id == null || id.isEmpty) {
      await p.remove('active_student_id');
    } else {
      await p.setString('active_student_id', id);
    }
  }

  // ===== Password hashing =====

  String _passwordDigest(String salt, String password) {
    List<int> bytes = utf8.encode('$salt:$password');

    // Keep the original algorithm for compatibility
    // with previously created student accounts.
    for (var i = 0; i < 12000; i++) {
      bytes = sha256.convert(bytes).bytes;
    }

    return sha256.convert(bytes).toString();
  }

  // ===== Create student profile =====

  Future<Map<String, dynamic>> createStudentProfile({
    required String firstName,
    required String lastName,
    required String username,
    required String password,
    int? grade,
    String? track,
    String? school,
    String? classroom,
    String? studentNumber,
    String? parentName,
    String? parentPhone,
    String? studentPhone,
    String? academicYear,
  }) async {
    final p = await _p;

    final cleanFirstName = firstName.trim();
    final cleanLastName = lastName.trim();
    final cleanUsername = username.trim();

    if (cleanUsername.isEmpty) {
      throw Exception('نام کاربری را وارد کنید.');
    }

    if (password.isEmpty) {
      throw Exception('رمز عبور را وارد کنید.');
    }

    final profiles = await getStudentProfiles();

    final normalizedUsername = cleanUsername.toLowerCase();

    final exists = profiles.any(
      (e) =>
          (e['username'] as String? ?? '')
              .trim()
              .toLowerCase() ==
          normalizedUsername,
    );

    if (exists) {
      throw Exception('این نام کاربری قبلاً ثبت شده است.');
    }

    final id =
        '${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(99999)}';

    final salt =
        '${Random.secure().nextInt(1 << 32)}_${DateTime.now().microsecondsSinceEpoch}';

    final profile = <String, dynamic>{
      'id': id,
      'firstName': cleanFirstName,
      'lastName': cleanLastName,
      'username': cleanUsername,
      'salt': salt,
      'passwordHash': _passwordDigest(salt, password),
      'photoPath': '',
      'studentNumber': studentNumber?.trim().isEmpty ?? true
          ? null
          : studentNumber!.trim(),
      'school': school?.trim().isEmpty ?? true ? null : school!.trim(),
      'classroom': classroom?.trim().isEmpty ?? true ? null : classroom!.trim(),
      'grade': grade,
      'track': track,
      'academicYear': academicYear?.trim().isEmpty ?? true
          ? null
          : academicYear!.trim(),
      'parentName': parentName?.trim().isEmpty ?? true ? null : parentName!.trim(),
      'parentPhone': parentPhone?.trim().isEmpty ?? true
          ? null
          : parentPhone!.trim(),
      'studentPhone': studentPhone?.trim().isEmpty ?? true
          ? null
          : studentPhone!.trim(),
      'enrollmentStatus': 'در انتظار تعیین کلاس',
      'accountStatus': 'فعال',
      'createdAt': DateTime.now().toIso8601String(),
    };

    // Migrate existing v5 single-student data.
    // Legacy keys are preserved and never deleted here.
    if (profiles.isEmpty) {
      const owned = <String>[
        'tasks',
        'planner',
        'flashcards',
        'notifications',
        'focus_seconds',
        'focus_minutes',
        'break_minutes',
        'music_volume',
        'music_path',
        'music_title',
        'theme_index',
        'animations_enabled',
        'display_name',
      ];

      for (final key in owned) {
        await _copyPreference(
          p,
          key,
          'student_${id}_$key',
        );
      }

      final focusKeys = p
          .getKeys()
          .where((k) => k.startsWith('focus_'))
          .toList();

      for (final key in focusKeys) {
        await _copyPreference(
          p,
          key,
          'student_${id}_$key',
        );
      }
    }

    profiles.add(profile);

    await p.setString(
      'student_profiles',
      jsonEncode(profiles),
    );

    await p.setString(
      'active_student_id',
      id,
    );

    final displayNameKey =
        'student_${id}_${AppConstants.kDisplayName}';

    if (!p.containsKey(displayNameKey)) {
      await p.setString(
        displayNameKey,
        cleanFirstName.isEmpty ? 'دانش‌آموز' : cleanFirstName,
      );
    }

    return profile;
  }

  // ===== Student login =====

  Future<Map<String, dynamic>?> loginStudentProfile(
    String username,
    String password,
  ) async {
    final profiles = await getStudentProfiles();

    final normalizedUsername = username.trim().toLowerCase();

    for (final profile in profiles) {
      final savedUsername =
          (profile['username'] as String? ?? '')
              .trim()
              .toLowerCase();

      if (savedUsername != normalizedUsername) {
        continue;
      }

      final salt = profile['salt'] as String? ?? '';
      final savedHash =
          profile['passwordHash'] as String? ?? '';

      if (_passwordDigest(salt, password) == savedHash) {
        final id = profile['id'];

        if (id is! String || id.isEmpty) {
          return null;
        }

        await setActiveStudentId(id);

        return profile;
      }
    }

    return null;
  }

  // ===== Update student profile =====

  Future<void> updateStudentProfile(
    String id,
    Map<String, dynamic> changes,
  ) async {
    final p = await _p;
    final profiles = await getStudentProfiles();

    final index = profiles.indexWhere(
      (e) => e['id'] == id,
    );

    if (index < 0) return;

    profiles[index] = {
      ...profiles[index],
      ...changes,
    };

    await p.setString(
      'student_profiles',
      jsonEncode(profiles),
    );
  }

  // ===== Delete student profile =====

  Future<void> deleteStudentProfile(String id) async {
    final p = await _p;
    final profiles = await getStudentProfiles();

    profiles.removeWhere(
      (e) => e['id'] == id,
    );

    await p.setString(
      'student_profiles',
      jsonEncode(profiles),
    );

    final keysToRemove = p
        .getKeys()
        .where((k) => k.startsWith('student_${id}_'))
        .toList();

    for (final key in keysToRemove) {
      await p.remove(key);
    }

    if (p.getString('active_student_id') == id) {
      await setActiveStudentId(
        profiles.isEmpty
            ? null
            : profiles.first['id'] as String,
      );
    }
  }

  // ===== Generic student data =====

  Future<String?> getStudentDataString(String key) async {
    return (await _p).getString(await _studentKey(key));
  }

  /// Read-only access to one student's data, without switching the active
  /// account. Used by the verified parent-child link (v11).
  Future<String?> readStudentDataStringFor(
    String studentId,
    String key,
  ) async {
    if (studentId.isEmpty) return null;
    return (await _p).getString('student_${studentId}_$key');
  }

  /// Verifies a student's username/password WITHOUT logging them in or
  /// changing the active account. Returns the profile when valid.
  Future<Map<String, dynamic>?> verifyStudentCredentials(
    String username,
    String password,
  ) async {
    final profiles = await getStudentProfiles();

    final normalizedUsername = username.trim().toLowerCase();

    for (final profile in profiles) {
      final savedUsername =
          (profile['username'] as String? ?? '')
              .trim()
              .toLowerCase();

      if (savedUsername != normalizedUsername) {
        continue;
      }

      final salt = profile['salt'] as String? ?? '';
      final savedHash =
          profile['passwordHash'] as String? ?? '';

      if (_passwordDigest(salt, password) == savedHash) {
        return profile;
      }
    }

    return null;
  }

  Future<void> setStudentDataString(
    String key,
    String value,
  ) async {
    await (await _p).setString(
      await _studentKey(key),
      value,
    );
  }

  // ===== Grade book =====

  Future<List<Map<String, dynamic>>> getGradeEntries() async {
    final raw = await getStudentDataString('grade_entries');

    if (raw == null) return [];

    try {
      final data = jsonDecode(raw);

      if (data is! List) return [];

      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveGradeEntries(
    List<Map<String, dynamic>> entries,
  ) async {
    await setStudentDataString(
      'grade_entries',
      jsonEncode(entries),
    );
  }

  /// Explicit-profile grade access for an authenticated teacher.
  /// Student-facing methods above remain scoped to the active student.
  Future<List<Map<String, dynamic>>> getGradeEntriesForStudent(String studentId) async {
    final raw = (await _p).getString('student_${studentId}_grade_entries');
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded.whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveGradeEntriesForStudent(
    String studentId,
    List<Map<String, dynamic>> entries,
  ) async {
    await (await _p).setString(
      'student_${studentId}_grade_entries',
      jsonEncode(entries),
    );
  }

  // ===== Exam calendar =====

  Future<List<Map<String, dynamic>>> getExamCalendarEntries() async {
    final raw = await getStudentDataString('exam_calendar');

    if (raw == null) return [];

    try {
      final data = jsonDecode(raw);

      if (data is! List) return [];

      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveExamCalendarEntries(
    List<Map<String, dynamic>> entries,
  ) async {
    await setStudentDataString(
      'exam_calendar',
      jsonEncode(entries),
    );
  }

  /// Explicit-profile exam calendar access for an authenticated teacher.
  Future<List<Map<String, dynamic>>> getExamCalendarEntriesForStudent(String studentId) async {
    final raw = (await _p).getString('student_${studentId}_exam_calendar');
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded.whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveExamCalendarEntriesForStudent(
    String studentId,
    List<Map<String, dynamic>> entries,
  ) async {
    await (await _p).setString(
      'student_${studentId}_exam_calendar',
      jsonEncode(entries),
    );
  }

  // ===== Role =====

  Future<String?> getRole() async {
    return (await _p).getString(AppConstants.kRole);
  }

  Future<void> setRole(String role) async {
    await (await _p).setString(
      AppConstants.kRole,
      role,
    );
  }

  Future<void> clearRole() async {
    await (await _p).remove(AppConstants.kRole);
  }

  // ===== Display name =====

  Future<String?> getDisplayName() async {
    return (await _p).getString(
      await _studentKey(AppConstants.kDisplayName),
    );
  }

  Future<void> setDisplayName(String name) async {
    await (await _p).setString(
      await _studentKey(AppConstants.kDisplayName),
      name,
    );
  }

  // ===== Theme =====

  Future<int> getThemeIndex() async {
    return (await _p).getInt(
          await _studentKey(AppConstants.kThemeIndex),
        ) ??
        0;
  }

  Future<void> setThemeIndex(int index) async {
    await (await _p).setInt(
      await _studentKey(AppConstants.kThemeIndex),
      index,
    );
  }

  // ===== Animations =====

  Future<bool> getAnimationsEnabled() async {
    return (await _p).getBool(
          await _studentKey(AppConstants.kAnimationsEnabled),
        ) ??
        true;
  }

  Future<void> setAnimationsEnabled(bool enabled) async {
    await (await _p).setBool(
      await _studentKey(AppConstants.kAnimationsEnabled),
      enabled,
    );
  }

  // ===== Music =====

  Future<String?> getMusicPath() async {
    return (await _p).getString(
      await _studentKey(AppConstants.kMusicPath),
    );
  }

  Future<void> setMusicPath(String? path) async {
    final p = await _p;
    final key = await _studentKey(AppConstants.kMusicPath);

    if (path == null) {
      await p.remove(key);
    } else {
      await p.setString(key, path);
    }
  }

  Future<String?> getMusicTitle() async {
    return (await _p).getString(
      await _studentKey(AppConstants.kMusicTitle),
    );
  }

  Future<void> setMusicTitle(String? title) async {
    final p = await _p;
    final key = await _studentKey(AppConstants.kMusicTitle);

    if (title == null) {
      await p.remove(key);
    } else {
      await p.setString(key, title);
    }
  }

  Future<String?> getMusicCoverPath() async {
    return (await _p).getString(
      await _studentKey(AppConstants.kMusicCoverPath),
    );
  }

  Future<void> setMusicCoverPath(String? path) async {
    final p = await _p;
    final key = await _studentKey(AppConstants.kMusicCoverPath);
    if (path == null || path.isEmpty) {
      await p.remove(key);
    } else {
      await p.setString(key, path);
    }
  }

  Future<double> getMusicVolume() async {
    return (await _p).getDouble(
          await _studentKey(AppConstants.kMusicVolume),
        ) ??
        0.6;
  }

  Future<void> setMusicVolume(double volume) async {
    await (await _p).setDouble(
      await _studentKey(AppConstants.kMusicVolume),
      volume,
    );
  }

  Future<List<Map<String, dynamic>>> getMusicPlaylists() async {
    final raw = (await _p).getString(
      await _studentKey('music_playlists'),
    );
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded.whereType<Map>().map(
        (item) => Map<String, dynamic>.from(item),
      ).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> setMusicPlaylists(List<Map<String, dynamic>> playlists) async {
    await (await _p).setString(
      await _studentKey('music_playlists'),
      jsonEncode(playlists),
    );
  }

  // ===== Tasks =====

  Future<List<Task>> getTasks() async {
    final raw = (await _p).getString(
      await _studentKey('tasks'),
    );

    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! List) return [];

      return decoded
          .whereType<Map>()
          .map(
            (e) => Task.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveTasks(List<Task> tasks) async {
    final list = tasks.map((t) => t.toJson()).toList();

    await (await _p).setString(
      await _studentKey('tasks'),
      jsonEncode(list),
    );
  }

  // ===== Planner =====

  Future<List<PlannerEntry>> getPlanner() async {
    final raw = (await _p).getString(
      await _studentKey('planner'),
    );

    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! List) return [];

      return decoded
          .whereType<Map>()
          .map(
            (e) => PlannerEntry.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> savePlanner(List<PlannerEntry> entries) async {
    final list = entries.map((e) => e.toJson()).toList();

    await (await _p).setString(
      await _studentKey('planner'),
      jsonEncode(list),
    );
  }

  // ===== Flashcards =====

  Future<List<Flashcard>> getFlashcards() async {
    final raw = (await _p).getString(
      await _studentKey('flashcards'),
    );

    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! List) return [];

      return decoded
          .whereType<Map>()
          .map(
            (e) => Flashcard.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveFlashcards(List<Flashcard> cards) async {
    final list = cards.map((c) => c.toJson()).toList();

    await (await _p).setString(
      await _studentKey('flashcards'),
      jsonEncode(list),
    );
  }

  // ===== Notifications =====

  Future<List<AppNotification>> getNotifications() async {
    final raw = (await _p).getString(
      await _studentKey('notifications'),
    );

    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! List) return [];

      return decoded
          .whereType<Map>()
          .map(
            (e) => AppNotification.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveNotifications(
    List<AppNotification> notifications,
  ) async {
    final list = notifications.map((n) => n.toJson()).toList();

    await (await _p).setString(
      await _studentKey('notifications'),
      jsonEncode(list),
    );
  }

  // ===== Learning content =====

  // Shared between students and managed locally by admin.

  Future<List<LearningContent>> getLearningContents() async {
    final raw = (await _p).getString('learning_contents');

    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! List) return [];

      final contents = <LearningContent>[];

      for (final entry in decoded) {
        if (entry is! Map) continue;

        try {
          contents.add(
            LearningContent.fromJson(
              Map<String, dynamic>.from(entry),
            ),
          );
        } catch (_) {
          // Skip damaged records.
        }
      }

      return contents;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveLearningContents(
    List<LearningContent> contents,
  ) async {
    final list = contents.map((e) => e.toJson()).toList();

    await (await _p).setString(
      'learning_contents',
      jsonEncode(list),
    );
  }

  // ===== Locally managed exams =====

  // Shared exam data managed by admin.

  Future<List<Exam>> getExams() async {
    final raw = (await _p).getString('managed_exams');

    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! List) return [];

      return decoded
          .whereType<Map>()
          .map(
            (e) => Exam.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveExams(List<Exam> exams) async {
    final list = exams.map((e) => e.toJson()).toList();

    await (await _p).setString(
      'managed_exams',
      jsonEncode(list),
    );
  }

  // ===== Focus timer =====

  Future<int> getFocusSeconds() async {
    return (await _p).getInt(
          await _studentKey('focus_seconds'),
        ) ??
        0;
  }

  Future<int> getFocusMinutes() async {
    return (await _p).getInt(
          await _studentKey('focus_minutes'),
        ) ??
        25;
  }

  Future<int> getBreakMinutes() async {
    return (await _p).getInt(
          await _studentKey('break_minutes'),
        ) ??
        5;
  }

  Future<void> saveTimerMinutes({
    required int focus,
    required int rest,
  }) async {
    final p = await _p;

    await p.setInt(
      await _studentKey('focus_minutes'),
      focus,
    );

    await p.setInt(
      await _studentKey('break_minutes'),
      rest,
    );
  }

  Future<void> addFocusSeconds(int seconds) async {
    if (seconds <= 0) return;

    final p = await _p;

    final totalKey = await _studentKey('focus_seconds');

    await p.setInt(
      totalKey,
      (p.getInt(totalKey) ?? 0) + seconds,
    );

    final now = DateTime.now();

    final dailyKey = await _studentKey(
      'focus_${now.year}_${now.month}_${now.day}',
    );

    await p.setInt(
      dailyKey,
      (p.getInt(dailyKey) ?? 0) + seconds,
    );
  }

  Future<int> getFocusSecondsForDay(DateTime day) async {
    final p = await _p;

    final key = await _studentKey(
      'focus_${day.year}_${day.month}_${day.day}',
    );

    return p.getInt(key) ?? 0;
  }

  Future<int> getFocusSecondsForWeek() async {
    final now = DateTime.now();

    var total = 0;

    for (var i = 0; i < 7; i++) {
      final day = now.subtract(Duration(days: i));

      total += await getFocusSecondsForDay(day);
    }

    return total;
  }

  // ===== Clear current student's data =====

  Future<void> clearAll() async {
    final p = await _p;

    final keys = <String>[
      'tasks',
      'planner',
      'flashcards',
      'notifications',
      'grade_entries',
      'exam_calendar',
      'focus_seconds',
      'focus_minutes',
      'break_minutes',
      AppConstants.kDisplayName,
      AppConstants.kMusicPath,
      AppConstants.kMusicTitle,
      AppConstants.kMusicCoverPath,
      AppConstants.kMusicVolume,
      AppConstants.kThemeIndex,
      AppConstants.kAnimationsEnabled,
    ];

    for (final key in keys) {
      await p.remove(await _studentKey(key));
    }

    // Remove daily focus records for the active student.
    final activeId = p.getString('active_student_id');

    if (activeId != null && activeId.isNotEmpty) {
      final prefix = 'student_${activeId}_';

      final focusKeys = p
          .getKeys()
          .where(
            (key) =>
                key.startsWith(prefix) &&
                key.contains('focus_'),
          )
          .toList();

      for (final key in focusKeys) {
        await p.remove(key);
      }
    }

    // Shared admin content and managed exams are preserved.
    // Student profiles and login credentials are also preserved.
  }
}
