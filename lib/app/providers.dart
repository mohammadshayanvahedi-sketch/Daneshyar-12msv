
 // ===== App state: role, theme, animations, music — using Riverpod =====
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants.dart';
import '../services/storage_service.dart';
import '../data/models/learning_content.dart';
import '../data/models/curriculum.dart';
import '../data/models/attendance.dart';
import '../data/models/teacher.dart';
import '../data/models/deputy.dart';
import '../data/models/video_item.dart';
import '../data/models/sms.dart';
import '../services/v12_storage_service.dart';
import '../services/offline_ai_service.dart';
import '../app/theme/app_colors.dart';

final storageProvider = Provider<StorageService>((ref) => StorageService());

final activeStudentIdProvider =
    StateNotifierProvider<ActiveStudentIdNotifier, String?>((ref) {
  return ActiveStudentIdNotifier(ref.watch(storageProvider));
});

class ActiveStudentIdNotifier extends StateNotifier<String?> {
  ActiveStudentIdNotifier(this._storage) : super(null) { _load(); }
  final StorageService _storage;
  int _revision = 0;
  Future<void> _load() async {
    final revision = _revision;
    final id = await _storage.getActiveStudentId();
    if (revision == _revision) state = id;
  }
  Future<void> set(String? id) async {
    _revision++;
    await _storage.setActiveStudentId(id);
    state = id;
  }
}

final activeStudentProfileProvider =
    FutureProvider<Map<String, dynamic>?>((ref) async {
  final storage = ref.watch(storageProvider);
  final activeId = ref.watch(activeStudentIdProvider) ??
      await storage.getActiveStudentId();
  if (activeId == null || activeId.isEmpty) return null;
  final profiles = await storage.getStudentProfiles();
  for (final profile in profiles) {
    if (profile['id'] == activeId) return profile;
  }
  return null;
});

// ----- Role -----
final roleProvider = StateNotifierProvider<RoleNotifier, String?>((ref) {
  return RoleNotifier(ref.watch(storageProvider));
});

class RoleNotifier extends StateNotifier<String?> {
  RoleNotifier(this._storage) : super(null) {
    _load();
  }

  final StorageService _storage;

  Future<void> _load() async {
    final savedRole = await _storage.getRole();
    if (savedRole == 'admin') {
      await _storage.setRole('organization_manager');
      state = 'organization_manager';
      return;
    }
    state = savedRole;
  }

  Future<void> setRole(String role) async {
    await _storage.setRole(role);
    state = role;
  }

  Future<void> clear() async {
    await _storage.clearRole();
    state = null;
  }
}

// ----- Theme index (background gradient) -----
final themeIndexProvider =
    StateNotifierProvider<ThemeIndexNotifier, int>((ref) {
  ref.watch(activeStudentIdProvider);
  return ThemeIndexNotifier(ref.watch(storageProvider));
});

class ThemeIndexNotifier extends StateNotifier<int> {
  ThemeIndexNotifier(this._storage) : super(0) {
    _load();
  }

  final StorageService _storage;

  Future<void> _load() async {
    state = await _storage.getThemeIndex();
  }

  Future<void> set(int i) async {
    await _storage.setThemeIndex(i);
    state = i;
  }
}

final bgGradientProvider = Provider<List<Color>>((ref) {
  final i = ref.watch(themeIndexProvider);

  final clamped =
      i.clamp(0, AppColors.bgThemes.length - 1).toInt();

  return AppColors.bgThemes[clamped];
});

// ----- Animations enabled -----
final animationsProvider =
    StateNotifierProvider<AnimationsNotifier, bool>((ref) {
  ref.watch(activeStudentIdProvider);
  return AnimationsNotifier(ref.watch(storageProvider));
});

class AnimationsNotifier extends StateNotifier<bool> {
  AnimationsNotifier(this._storage) : super(true) {
    _load();
  }

  final StorageService _storage;

  Future<void> _load() async {
    state = await _storage.getAnimationsEnabled();
  }

  Future<void> set(bool v) async {
    await _storage.setAnimationsEnabled(v);
    state = v;
  }
}

// ----- Display name -----
final displayNameProvider =
    StateNotifierProvider<DisplayNameNotifier, String>((ref) {
  ref.watch(activeStudentIdProvider);
  return DisplayNameNotifier(ref.watch(storageProvider));
});

class DisplayNameNotifier extends StateNotifier<String> {
  DisplayNameNotifier(this._storage) : super('دانش‌آموز') {
    _load();
  }

  final StorageService _storage;

  Future<void> _load() async {
    final v = await _storage.getDisplayName();

    if (v != null && v.isNotEmpty) {
      state = v;
    }
  }

  Future<void> set(String name) async {
    await _storage.setDisplayName(name);
    state = name;
  }
}

// ----- Admin authentication (local demo) -----
final adminAuthedProvider = StateProvider<bool>((ref) => false);

// In-memory teacher session; it is intentionally cleared when the app restarts.
final currentTeacherIdProvider = StateProvider<String?>((ref) => null);
final currentDeputyIdProvider = StateProvider<String?>((ref) => null);

// ----- Local role permissions (demo/offline) -----
const Map<String, Set<String>> _defaultRolePermissions = {
  'teacher': {'tasks', 'attendance', 'timetable', 'announcements', 'chat', 'server'},
  'deputy': {'users', 'students', 'teachers', 'classes', 'tasks', 'attendance', 'timetable', 'announcements', 'stats', 'chat', 'server'},
  'parent': {'tasks', 'attendance', 'timetable', 'announcements', 'chat'},
};

final rolePermissionsProvider = StateNotifierProvider<RolePermissionsNotifier, Map<String, Set<String>>>((ref) {
  return RolePermissionsNotifier();
});

class RolePermissionsNotifier extends StateNotifier<Map<String, Set<String>>> {
  RolePermissionsNotifier() : super(_defaultRolePermissions) { _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('v8_role_permissions');
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final next = <String, Set<String>>{};
      for (final role in _defaultRolePermissions.keys) {
        final values = decoded[role];
        next[role] = values is List ? values.whereType<String>().toSet() : _defaultRolePermissions[role]!;
      }
      if (mounted) state = next;
    } catch (_) {
      // Keep safe defaults if a local preference is damaged.
    }
  }

  Future<void> setPermission(String role, String module, bool enabled) async {
    final next = <String, Set<String>>{for (final entry in state.entries) entry.key: {...entry.value}};
    final permissions = next.putIfAbsent(role, () => <String>{});
    if (enabled) { permissions.add(module); } else { permissions.remove(module); }
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('v8_role_permissions', jsonEncode({for (final entry in next.entries) entry.key: entry.value.toList()}));
  }

  Future<void> resetDefaults() async {
    state = _defaultRolePermissions;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('v8_role_permissions');
  }
}


// Convenience: app version string
final appVersionProvider =
    Provider<String>((_) => AppConstants.version);


// ----- Offline learning content -----
final learningContentLoadedProvider =
    StateProvider<bool>((ref) => false);

final learningContentProvider =
    StateNotifierProvider<LearningContentNotifier, List<LearningContent>>((ref) {
  return LearningContentNotifier(
    ref.watch(storageProvider),
    () {
      ref.read(learningContentLoadedProvider.notifier).state = true;
    },
  );
});

class LearningContentNotifier extends StateNotifier<List<LearningContent>> {
  LearningContentNotifier(this._storage, this._onLoaded)
      : super(const []) {
    _ready = _load();
  }

  final StorageService _storage;
  final VoidCallback _onLoaded;
  late final Future<void> _ready;

  Future<void> _load() async {
    state = await _storage.getLearningContents();
    _onLoaded();
  }

  Future<void> save(LearningContent item) async {
    await _ready;
    final index = state.indexWhere((existing) => existing.id == item.id);
    final next = [...state];
    if (index == -1) {
      next.insert(0, item);
    } else {
      next[index] = item;
    }
    await _storage.saveLearningContents(next);
    state = next;
  }

  Future<void> delete(String id) async {
    await _ready;
    final next = state.where((item) => item.id != id).toList();
    await _storage.saveLearningContents(next);
    state = next;
  }

  Future<void> clearInMemory() async {
    await _ready;
    state = const [];
  }
}

// ===== VIP 12 providers =====

final v12StorageProvider = Provider<V12StorageService>((ref) => V12StorageService());

final offlineAiProvider = Provider<OfflineAiService>(
  (ref) => OfflineAiService(ref.watch(storageProvider)),
);

// ----- Fully manager-managed curriculum (no fixed book/lesson catalog) -----
final curriculumProvider =
    StateNotifierProvider<CurriculumNotifier, List<CurriculumSubject>>(
        (ref) {
  return CurriculumNotifier(ref.watch(v12StorageProvider));
});

class CurriculumNotifier extends StateNotifier<List<CurriculumSubject>> {
  CurriculumNotifier(this._v12) : super(const []) {
    _ready = _load();
  }

  final V12StorageService _v12;
  late final Future<void> _ready;
  Future<void> get ready => _ready;

  Future<void> _load() async {
    // Every visible book is created and maintained by an authorized manager.
    // The historical seed catalog is deliberately not injected into runtime
    // state, so no hard-coded book or lesson can reappear after deletion.
    final overrides = await _v12.readCurriculumOverrides();
    state = overrides.values
        .where((subject) => !subject.archived)
        .toList()
      ..sort((a, b) {
        final gradeOrder = a.grade.number.compareTo(b.grade.number);
        if (gradeOrder != 0) return gradeOrder;
        final trackOrder = a.track.index.compareTo(b.track.index);
        if (trackOrder != 0) return trackOrder;
        return a.title.compareTo(b.title);
      });
  }

  List<CurriculumSubject> forCombination(AcademicGrade grade, AcademicTrack track) {
    return state.where((s) => s.grade == grade && s.track == track).toList();
  }

  Future<void> save(CurriculumSubject subject) async {
    // Wait for initial storage read before writing, otherwise a first
    // edit made during startup could race the initial load and appear lost.
    await _ready;
    await _v12.saveCurriculumOverride(subject);
    await _load();
  }

  Future<void> remove(String id) async {
    // Soft-archive the record so it remains deleted after app restarts.
    final matches = state.where((subject) => subject.id == id);
    if (matches.isEmpty) return;
    await save(matches.first.copyWith(archived: true));
  }
}

// ----- Attendance -----
final attendanceProvider =
    StateNotifierProvider<AttendanceNotifier, List<AttendanceRecord>>((ref) {
  return AttendanceNotifier(ref.watch(v12StorageProvider));
});

class AttendanceNotifier extends StateNotifier<List<AttendanceRecord>> {
  AttendanceNotifier(this._v12) : super(const []) {
    _load();
  }

  final V12StorageService _v12;

  Future<void> _load() async {
    state = await _v12.readAttendance();
  }

  Future<AttendanceRecord?> add(AttendanceRecord record) async {
    final created = await _v12.addAttendance(record);
    if (created != null) {
      state = [...state, created];
    }
    return created;
  }

  Future<void> update(AttendanceRecord record) async {
    await _v12.updateAttendance(record);
    final index = state.indexWhere((r) => r.id == record.id);
    if (index >= 0) {
      final next = [...state];
      next[index] = record;
      state = next;
    }
  }

  List<AttendanceRecord> pending() =>
      state.where((r) => r.approvalState == AttendanceApprovalState.pending).toList();

  List<AttendanceRecord> forTeacher(String teacherId) =>
      state.where((r) => r.teacherId == teacherId).toList();

  List<AttendanceRecord> forStudent(String studentId) =>
      state.where((r) => r.studentId == studentId).toList();
}

// ----- Teachers -----
final teachersProvider =
    StateNotifierProvider<TeachersNotifier, List<TeacherAccount>>((ref) {
  return TeachersNotifier(ref.watch(v12StorageProvider));
});

class TeachersNotifier extends StateNotifier<List<TeacherAccount>> {
  TeachersNotifier(this._v12) : super(const []) {
    _load();
  }

  final V12StorageService _v12;

  Future<void> _load() async {
    state = await _v12.readTeachers();
  }

  Future<void> reload() => _load();

  Future<TeacherAccount> createInvite({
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
    final invite = await _v12.createTeacherInvite(
      personnelCode: personnelCode,
      firstName: firstName,
      lastName: lastName,
      phone: phone,
      subject: subject,
      classes: classes,
      grades: grades,
      tracks: tracks,
      permissions: permissions,
    );
    state = [...state, invite];
    return invite;
  }

  Future<TeacherAccount> create({
    required String name,
    required String username,
    required String password,
    String? personnelCode,
    String? phone,
    String? subject,
    List<String> classes = const [],
    List<String> grades = const [],
  }) async {
    final teacher = await _v12.createTeacher(
      name: name,
      username: username,
      password: password,
      personnelCode: personnelCode,
      phone: phone,
      subject: subject,
      classes: classes,
      grades: grades,
    );
    state = [...state, teacher];
    return teacher;
  }

  Future<void> update(TeacherAccount teacher) async {
    final index = state.indexWhere((t) => t.id == teacher.id);
    if (index < 0) return;
    final code = (teacher.personnelCode ?? '').trim().toLowerCase();
    if (code.isNotEmpty && code.length < 4) {
      throw StateError('کد پرسنلی باید حداقل ۴ نویسه داشته باشد.');
    }
    if (code.isNotEmpty && state.any((t) =>
        t.id != teacher.id &&
        (t.personnelCode ?? '').trim().toLowerCase() == code)) {
      throw StateError('این کد پرسنلی برای معلم دیگری ثبت شده است.');
    }
    final next = [...state];
    next[index] = teacher;
    state = next;
    await _v12.saveTeachers(next);
  }
}

// ----- Deputy personnel accounts (kept separate from teachers) -----
final deputiesProvider =
    StateNotifierProvider<DeputiesNotifier, List<DeputyAccount>>((ref) {
  return DeputiesNotifier(ref.watch(v12StorageProvider));
});

class DeputiesNotifier extends StateNotifier<List<DeputyAccount>> {
  DeputiesNotifier(this._v12) : super(const []) {
    _load();
  }

  final V12StorageService _v12;

  Future<void> _load() async {
    state = await _v12.readDeputies();
  }

  Future<void> reload() => _load();

  Future<DeputyAccount> createInvite({
    required String personnelCode,
    required String firstName,
    required String lastName,
    String? phone,
    List<String> classes = const [],
    List<String> permissions = const [],
  }) async {
    final invite = await _v12.createDeputyInvite(
      personnelCode: personnelCode,
      firstName: firstName,
      lastName: lastName,
      phone: phone,
      classes: classes,
      permissions: permissions,
    );
    state = [...state, invite];
    return invite;
  }

  Future<void> update(DeputyAccount deputy) async {
    final index = state.indexWhere((item) => item.id == deputy.id);
    if (index < 0) return;
    final code = deputy.personnelCode.trim().toLowerCase();
    if (code.length < 4) {
      throw StateError('کد پرسنلی باید حداقل ۴ نویسه داشته باشد.');
    }
    if (state.any((item) =>
        item.id != deputy.id &&
        item.personnelCode.trim().toLowerCase() == code)) {
      throw StateError('این کد پرسنلی برای معاون دیگری ثبت شده است.');
    }
    final next = [...state];
    next[index] = deputy;
    await _v12.saveDeputies(next);
    state = next;
  }
}

// ----- Videos -----
final videosProvider =
    StateNotifierProvider<VideosNotifier, List<VideoItem>>((ref) {
  return VideosNotifier(ref.watch(v12StorageProvider));
});

class VideosNotifier extends StateNotifier<List<VideoItem>> {
  VideosNotifier(this._v12) : super(const []) {
    _load();
  }

  final V12StorageService _v12;

  Future<void> _load() async {
    state = await _v12.readVideos();
  }

  Future<VideoItem> add({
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
    final video = await _v12.addVideo(
      title: title,
      url: url,
      description: description,
      embedUrl: embedUrl,
      subjectId: subjectId,
      grade: grade,
      track: track,
      classId: classId,
      thumbnailUrl: thumbnailUrl,
    );
    state = [...state, video];
    return video;
  }

  Future<void> update(VideoItem video) async {
    final index = state.indexWhere((v) => v.id == video.id);
    if (index < 0) return;
    final next = [...state];
    next[index] = video;
    state = next;
    await _v12.saveVideos(next);
  }

  List<VideoItem> published() => state.where((v) => v.published).toList();
}

// ----- SMS config -----
final smsConfigProvider =
    StateNotifierProvider<SmsConfigNotifier, SmsConfig>((ref) {
  return SmsConfigNotifier(ref.watch(v12StorageProvider));
});

class SmsConfigNotifier extends StateNotifier<SmsConfig> {
  SmsConfigNotifier(this._v12) : super(const SmsConfig()) {
    _load();
  }

  final V12StorageService _v12;

  Future<void> _load() async {
    state = await _v12.readSmsConfig();
  }

  Future<void> save(SmsConfig config) async {
    await _v12.saveSmsConfig(config);
    state = config;
  }
}
