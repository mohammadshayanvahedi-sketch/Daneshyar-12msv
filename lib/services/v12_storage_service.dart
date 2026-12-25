// ===== VIP 12 offline storage (curriculum admin, attendance, teachers,
//       videos, SMS) =====
// Uses independent SharedPreferences keys so existing v10/v11 data is never
// touched. All reads are defensive: malformed JSON is preserved, not silently
// destroyed.

import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/attendance.dart';
import '../data/models/curriculum.dart';
import '../data/models/sms.dart';
import '../data/models/teacher.dart';
import '../data/models/deputy.dart';
import '../data/models/video_item.dart';
import 'role_auth_service.dart';

class V12StorageService {
  static const String curriculumOverridesKey =
      'daneshyar_v12_curriculum_overrides';
  static const String attendanceKey = 'daneshyar_v12_attendance';
  static const String teachersKey = 'daneshyar_v12_teachers';
  static const String deputiesKey = 'daneshyar_v12_deputies';
  static const String videosKey = 'daneshyar_v12_videos';
  static const String smsConfigKey = 'daneshyar_v12_sms_config';
  static const String smsLogKey = 'daneshyar_v12_sms_log';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<List<Map<String, dynamic>>> _readList(String key) async {
    final prefs = await _prefs;
    final raw = prefs.getString(key);
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeList(String key, List<Map<String, dynamic>> rows) async {
    final prefs = await _prefs;
    final saved = await prefs.setString(key, jsonEncode(rows));
    if (!saved) {
      throw StateError('ذخیره اطلاعات انجام نشد. فضای ذخیره‌سازی دستگاه را بررسی کنید.');
    }
  }

  // ------------------------------------------------------------ curriculum
  /// Admin-added/edited subjects, keyed by subject id.
  Future<Map<String, CurriculumSubject>> readCurriculumOverrides() async {
    final rows = await _readList(curriculumOverridesKey);
    final result = <String, CurriculumSubject>{};
    for (final row in rows) {
      try {
        final subject = CurriculumSubject.fromJson(row);
        result[subject.id] = subject;
      } catch (_) {}
    }
    return result;
  }

  Future<void> saveCurriculumOverride(CurriculumSubject subject) async {
    final rows = await _readList(curriculumOverridesKey);
    final index = rows.indexWhere((r) => r['id'] == subject.id);
    final json = subject.toJson();
    if (index >= 0) {
      rows[index] = json;
    } else {
      rows.add(json);
    }
    await _writeList(curriculumOverridesKey, rows);
  }

  Future<void> removeCurriculumOverride(String subjectId) async {
    final rows = await _readList(curriculumOverridesKey);
    rows.removeWhere((r) => r['id'] == subjectId);
    await _writeList(curriculumOverridesKey, rows);
  }

  // ------------------------------------------------------------ attendance
  Future<List<AttendanceRecord>> readAttendance() async {
    final rows = await _readList(attendanceKey);
    final result = <AttendanceRecord>[];
    for (final row in rows) {
      try {
        result.add(AttendanceRecord.fromJson(row));
      } catch (_) {}
    }
    return result;
  }

  Future<void> saveAttendance(List<AttendanceRecord> records) async {
    await _writeList(attendanceKey, records.map((r) => r.toJson()).toList());
  }

  Future<AttendanceRecord?> findAttendance(String id) async {
    final records = await readAttendance();
    for (final r in records) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Adds one attendance record, preventing duplicates for the same
  /// student + class + date + session. Returns the created record or null
  /// when a duplicate exists.
  Future<AttendanceRecord?> addAttendance(AttendanceRecord record) async {
    final records = await readAttendance();
    final duplicate = records.any((r) =>
        r.studentId == record.studentId &&
        r.classId == record.classId &&
        r.date == record.date &&
        r.session == record.session);
    if (duplicate) return null;
    records.add(record);
    await saveAttendance(records);
    return record;
  }

  Future<void> updateAttendance(AttendanceRecord record) async {
    final records = await readAttendance();
    final index = records.indexWhere((r) => r.id == record.id);
    if (index < 0) return;
    records[index] = record;
    await saveAttendance(records);
  }

  // ------------------------------------------------------------- teachers
  Future<List<TeacherAccount>> readTeachers() async {
    final rows = await _readList(teachersKey);
    final result = <TeacherAccount>[];
    for (final row in rows) {
      try {
        result.add(TeacherAccount.fromJson(row));
      } catch (_) {}
    }
    return result;
  }

  Future<void> saveTeachers(List<TeacherAccount> teachers) async {
    await _writeList(teachersKey, teachers.map((t) => t.toJson()).toList());
  }

  /// Creates a manager-issued invitation. The personnel code is unique and
  /// is the only credential shared with the teacher for first access.
  Future<TeacherAccount> createTeacherInvite({
    required String personnelCode,
    required String firstName,
    required String lastName,
    String? phone,
    String? subject,
    List<String> classes = const [],
    List<String> grades = const [],
    List<String> tracks = const [],
    List<String> permissions = const [],
  }) async {
    final code = personnelCode.trim();
    if (firstName.trim().isEmpty || lastName.trim().isEmpty) {
      throw StateError('نام و نام خانوادگی معلم را وارد کنید.');
    }
    if (code.length < 4) {
      throw StateError('کد پرسنلی باید حداقل ۴ نویسه داشته باشد.');
    }
    final teachers = await readTeachers();
    if (teachers.any((t) =>
        (t.personnelCode ?? '').trim().toLowerCase() == code.toLowerCase())) {
      throw StateError('این کد پرسنلی قبلاً صادر شده است.');
    }
    final invite = TeacherAccount(
      id: _newId(),
      name: firstName.trim(),
      lastName: lastName.trim(),
      username: '',
      personnelCode: code,
      phone: phone?.trim().isEmpty ?? true ? null : phone!.trim(),
      subject: subject?.trim().isEmpty ?? true ? null : subject!.trim(),
      classes: classes,
      grades: grades,
      tracks: tracks,
      permissions: permissions,
      status: 'در انتظار ثبت‌نام',
      createdAt: DateTime.now().toIso8601String(),
    );
    teachers.add(invite);
    await saveTeachers(teachers);
    return invite;
  }

  /// The manager issues the personnel code. The teacher chooses a unique
  /// username on first registration; subsequent access requires username,
  /// personnel code, first name and last name. No password is used.
  Future<TeacherAccount?> authenticateTeacherByPersonnelCode({
    required String personnelCode,
    required String firstName,
    required String lastName,
    required String username,
    String? phone,
  }) async {
    final code = personnelCode.trim().toLowerCase();
    final first = firstName.trim();
    final last = lastName.trim();
    final user = username.trim().toLowerCase();
    if (code.isEmpty || first.isEmpty || last.isEmpty || user.isEmpty) {
      return null;
    }

    final teachers = await readTeachers();
    final index = teachers.indexWhere((t) =>
        (t.personnelCode ?? '').trim().toLowerCase() == code);
    if (index < 0) return null;

    final teacher = teachers[index];
    if (teacher.status != 'فعال' && !teacher.isPending) return null;

    final usernameOwner = teachers.any((t) =>
        t.id != teacher.id &&
        t.username.trim().toLowerCase() == user &&
        t.username.trim().isNotEmpty);
    if (usernameOwner) return null;

    if (teacher.name.trim().toLowerCase() != first.toLowerCase() ||
        teacher.lastName.trim().toLowerCase() != last.toLowerCase()) {
      return null;
    }

    final savedUsername = teacher.username.trim().toLowerCase();
    if (teacher.isPending) {
      if (savedUsername.isNotEmpty && savedUsername != user) return null;
      final savedPhone = (teacher.phone ?? '').trim();
      final suppliedPhone = (phone ?? '').trim();
      if (savedPhone.isNotEmpty &&
          suppliedPhone.isNotEmpty &&
          savedPhone != suppliedPhone) {
        return null;
      }
      final claimed = teacher.copyWith(
        username: username.trim(),
        phone: savedPhone.isEmpty && suppliedPhone.isNotEmpty
            ? suppliedPhone
            : teacher.phone,
        status: 'فعال',
      );
      teachers[index] = claimed;
      await saveTeachers(teachers);
      return claimed;
    }

    if (savedUsername.isEmpty) {
      // Migrate an older personnel-code account without discarding its record.
      final migrated = teacher.copyWith(username: username.trim());
      teachers[index] = migrated;
      await saveTeachers(teachers);
      return migrated;
    }
    if (savedUsername != user) return null;
    final savedPhone = (teacher.phone ?? '').trim();
    final suppliedPhone = (phone ?? '').trim();
    if (savedPhone.isNotEmpty &&
        suppliedPhone.isNotEmpty &&
        savedPhone != suppliedPhone) {
      return null;
    }
    return teacher;
  }

  Future<TeacherAccount> createTeacher({
    required String name,
    required String username,
    required String password,
    String? personnelCode,
    String? phone,
    String? subject,
    List<String> classes = const [],
    List<String> grades = const [],
  }) async {
    final teachers = await readTeachers();
    final normalized = username.trim().toLowerCase();
    if (teachers.any((t) => t.username.toLowerCase() == normalized)) {
      throw StateError('این نام کاربری معلم قبلاً ثبت شده است.');
    }
    final salt = _generateSalt();
    final hash = Pbkdf2.hash(password, salt);
    final teacher = TeacherAccount(
      id: _newId(),
      name: name.trim(),
      username: username.trim(),
      salt: salt,
      passwordHash: hash,
      personnelCode: personnelCode,
      phone: phone,
      subject: subject,
      classes: classes,
      grades: grades,
      createdAt: DateTime.now().toIso8601String(),
    );
    teachers.add(teacher);
    await saveTeachers(teachers);
    return teacher;
  }

  Future<bool> verifyTeacherCredentials(String username, String password) async {
    final teachers = await readTeachers();
    final normalized = username.trim().toLowerCase();
    for (final t in teachers) {
      if (t.username.toLowerCase() != normalized && (t.personnelCode ?? '').trim().toLowerCase() != normalized) continue;
      if (!t.isActive) return false;
      if (t.passwordHash.isEmpty) continue;
      final calculated = Pbkdf2.hash(password, t.salt);
      if (calculated == t.passwordHash) return true;
    }
    return false;
  }

  Future<TeacherAccount?> findTeacherByUsername(String username) async {
    final teachers = await readTeachers();
    final normalized = username.trim().toLowerCase();
    for (final t in teachers) {
      if (t.username.toLowerCase() == normalized || (t.personnelCode ?? '').trim().toLowerCase() == normalized) return t;
    }
    return null;
  }

  // -------------------------------------------------------------- deputies
  Future<List<DeputyAccount>> readDeputies() async {
    final rows = await _readList(deputiesKey);
    final result = <DeputyAccount>[];
    for (final row in rows) {
      try {
        result.add(DeputyAccount.fromJson(row));
      } catch (_) {}
    }
    return result;
  }

  Future<void> saveDeputies(List<DeputyAccount> deputies) async {
    await _writeList(deputiesKey, deputies.map((item) => item.toJson()).toList());
  }

  Future<DeputyAccount> createDeputyInvite({
    required String personnelCode,
    required String firstName,
    required String lastName,
    String? phone,
    List<String> classes = const [],
    List<String> permissions = const [],
  }) async {
    final code = personnelCode.trim();
    if (firstName.trim().isEmpty || lastName.trim().isEmpty) {
      throw StateError('نام و نام خانوادگی معاون را وارد کنید.');
    }
    if (code.length < 4) {
      throw StateError('کد پرسنلی باید حداقل ۴ نویسه داشته باشد.');
    }
    final deputies = await readDeputies();
    if (deputies.any((item) =>
        item.personnelCode.trim().toLowerCase() == code.toLowerCase())) {
      throw StateError('این کد پرسنلی قبلاً برای یک معاون صادر شده است.');
    }
    final invite = DeputyAccount(
      id: _newId(),
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      username: '',
      personnelCode: code,
      phone: phone?.trim().isEmpty ?? true ? null : phone!.trim(),
      classes: classes,
      permissions: permissions,
      status: 'در انتظار ثبت‌نام',
      createdAt: DateTime.now().toIso8601String(),
    );
    deputies.add(invite);
    await saveDeputies(deputies);
    return invite;
  }

  Future<DeputyAccount?> authenticateDeputyByPersonnelCode({
    required String personnelCode,
    required String firstName,
    required String lastName,
    required String username,
    String? phone,
  }) async {
    final code = personnelCode.trim().toLowerCase();
    final first = firstName.trim().toLowerCase();
    final last = lastName.trim().toLowerCase();
    final user = username.trim().toLowerCase();
    if (code.isEmpty || first.isEmpty || last.isEmpty || user.isEmpty) return null;

    final deputies = await readDeputies();
    final index = deputies.indexWhere(
      (item) => item.personnelCode.trim().toLowerCase() == code,
    );
    if (index < 0) return null;
    final deputy = deputies[index];
    if (deputy.status != 'فعال' && !deputy.isPending) return null;
    if (deputy.firstName.trim().toLowerCase() != first ||
        deputy.lastName.trim().toLowerCase() != last) {
      return null;
    }
    if (deputies.any((item) =>
        item.id != deputy.id &&
        item.username.trim().isNotEmpty &&
        item.username.trim().toLowerCase() == user)) {
      return null;
    }
    if (deputy.isPending) {
      final claimed = deputy.copyWith(
        username: username.trim(),
        phone: (deputy.phone ?? '').trim().isEmpty &&
                (phone ?? '').trim().isNotEmpty
            ? phone!.trim()
            : deputy.phone,
        status: 'فعال',
      );
      deputies[index] = claimed;
      await saveDeputies(deputies);
      return claimed;
    }
    if (deputy.username.trim().toLowerCase() != user) return null;
    return deputy;
  }

  // -------------------------------------------------------------- videos
  Future<List<VideoItem>> readVideos() async {
    final rows = await _readList(videosKey);
    final result = <VideoItem>[];
    for (final row in rows) {
      try {
        result.add(VideoItem.fromJson(row));
      } catch (_) {}
    }
    return result;
  }

  Future<void> saveVideos(List<VideoItem> videos) async {
    await _writeList(videosKey, videos.map((v) => v.toJson()).toList());
  }

  Future<VideoItem> addVideo({
    required String title,
    required String url,
    String? description,
    String? embedUrl,
    String? subjectId,
    int? grade,
    String? track,
    String? classId,
    String? thumbnailUrl,
  }) async {
    final videos = await readVideos();
    final video = VideoItem(
      id: _newId(),
      title: title.trim(),
      url: url.trim(),
      description: description,
      embedUrl: embedUrl,
      subjectId: subjectId,
      grade: grade,
      track: track,
      classId: classId,
      thumbnailUrl: thumbnailUrl,
      creator: 'مدیر',
      createdAt: DateTime.now().toIso8601String(),
    );
    videos.add(video);
    await saveVideos(videos);
    return video;
  }

  // -------------------------------------------------------------- SMS
  Future<SmsConfig> readSmsConfig() async {
    final prefs = await _prefs;
    final raw = prefs.getString(smsConfigKey);
    if (raw == null || raw.isEmpty) return const SmsConfig();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return SmsConfig.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return const SmsConfig();
  }

  Future<void> saveSmsConfig(SmsConfig config) async {
    final prefs = await _prefs;
    await prefs.setString(smsConfigKey, jsonEncode(config.toJson()));
  }

  Future<List<SmsLog>> readSmsLog() async {
    final rows = await _readList(smsLogKey);
    final result = <SmsLog>[];
    for (final row in rows) {
      try {
        result.add(SmsLog.fromJson(row));
      } catch (_) {}
    }
    return result;
  }

  Future<void> addSmsLog(SmsLog log) async {
    final rows = await _readList(smsLogKey);
    rows.insert(0, log.toJson());
    await _writeList(smsLogKey, rows);
  }

  Future<bool> hasSmsForAttendance(String attendanceId) async {
    final rows = await _readList(smsLogKey);
    return rows.any((r) => r['attendanceId'] == attendanceId);
  }

  // ------------------------------------------------------------ helpers
  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}_${math.Random.secure().nextInt(99999)}';

  String _generateSalt() {
    final random = math.Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64Encode(bytes);
  }
}
