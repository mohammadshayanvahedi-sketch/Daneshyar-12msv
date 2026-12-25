import 'dart:convert';
import 'dart:math' as math;
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local single-device directory. Codes are salted hashes and bound to usernames.
class OfflineSchoolDirectory {
  static const _key = 'daneshyar_vip12_offline_school_directory';
  static const _welcomeKey = 'daneshyar_vip12_student_welcome';
  static const _motivationKey = 'daneshyar_vip12_student_motivation';

  String _salt() {
    final r = math.Random.secure();
    return base64Encode(List<int>.generate(24, (_) => r.nextInt(256)));
  }

  String _hash(String code, String salt) =>
      base64Encode(Hmac(sha256, utf8.encode(code)).convert(utf8.encode(salt)).bytes);

  Future<Map<String, dynamic>> _read() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null) return {'organization': null, 'schools': <dynamic>[]};
    try {
      final value = jsonDecode(raw);
      return value is Map ? Map<String, dynamic>.from(value) : {'organization': null, 'schools': <dynamic>[]};
    } catch (_) {
      return {'organization': null, 'schools': <dynamic>[]};
    }
  }

  Future<void> _write(Map<String, dynamic> data) async {
    final p = await SharedPreferences.getInstance();
    if (!await p.setString(_key, jsonEncode(data))) {
      throw StateError('ذخیره اطلاعات محلی انجام نشد.');
    }
  }

  Future<bool> hasOrganizationManager() async => (await _read())['organization'] != null;

  Future<String> createOrganizationManager({required String username, required String fullName, required String code}) async {
    final data = await _read();
    if (data['organization'] != null) throw StateError('مدیر مجموعه قبلاً ساخته شده است.');
    if (username.trim().isEmpty || fullName.trim().isEmpty || code.trim().length < 6) {
      throw ArgumentError('نام کاربری، نام کامل و کد حداقل ۶ رقمی لازم است.');
    }
    final salt = _salt();
    data['organization'] = {'username': username.trim(), 'name': fullName.trim(), 'salt': salt, 'hash': _hash(code.trim(), salt)};
    await _write(data);
    return 'مدیر مجموعه ساخته شد.';
  }

  Future<Map<String, dynamic>?> authenticate(String role, String username, String code, {String schoolName = ''}) async {
    final data = await _read();
    if (role == 'organization_manager') {
      final item = data['organization'];
      if (item is! Map) return null;
      final row = Map<String, dynamic>.from(item);
      if (row['username'] != username.trim()) return null;
      if (_hash(code.trim(), row['salt'].toString()) != row['hash']) return null;
      return {'name': row['name'], 'username': row['username'], 'role': role};
    }
    if (role != 'school_manager') return null;
    final schools = (data['schools'] as List? ?? const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    for (final school in schools) {
      final manager = school['manager'];
      if (manager is! Map) continue;
      final row = Map<String, dynamic>.from(manager);
      if (row['username'] != username.trim()) continue;
      if (school['name'].toString().trim().toLowerCase() != schoolName.trim().toLowerCase()) continue;
      if (_hash(code.trim(), row['salt'].toString()) != row['hash']) continue;
      return {'name': row['name'], 'username': row['username'], 'schoolId': school['id'], 'schoolName': school['name'], 'role': role};
    }
    return null;
  }

  Future<void> createSchool({required String schoolName, required String managerName, required String username, required String code}) async {
    final data = await _read();
    if (data['organization'] == null) throw StateError('ابتدا مدیر مجموعه باید ساخته شود.');
    final schools = (data['schools'] as List? ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    if (schoolName.trim().isEmpty || managerName.trim().isEmpty || username.trim().isEmpty || code.trim().length < 6) {
      throw ArgumentError('همه فیلدها را کامل کن؛ کد باید حداقل ۶ رقم باشد.');
    }
    final used = schools.any((s) => (s['manager'] as Map?)?['username'] == username.trim());
    if (used || (data['organization'] as Map)['username'] == username.trim()) throw StateError('این نام کاربری قبلاً استفاده شده است.');
    final salt = _salt();
    schools.add({
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'name': schoolName.trim(),
      'manager': {'name': managerName.trim(), 'username': username.trim(), 'salt': salt, 'hash': _hash(code.trim(), salt)},
      'createdAt': DateTime.now().toIso8601String(),
    });
    data['schools'] = schools;
    await _write(data);
  }

  Future<List<Map<String, dynamic>>> schools() async {
    final rows = (await _read())['schools'] as List? ?? const [];
    return rows.whereType<Map>().map((e) {
      final row = Map<String, dynamic>.from(e);
      final manager = row['manager'] as Map? ?? {};
      return {'id': row['id'], 'name': row['name'], 'managerName': manager['name'], 'username': manager['username']};
    }).toList();
  }

  Future<void> saveStudentMessages({required String welcome, required String motivation}) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_welcomeKey, welcome.trim());
    await p.setString(_motivationKey, motivation.trim());
  }

  Future<Map<String, String>> studentMessages() async {
    final p = await SharedPreferences.getInstance();
    return {
      'welcome': p.getString(_welcomeKey) ?? 'به دانش‌یار خوش آمدی!',
      'motivation': p.getString(_motivationKey) ?? 'هر روز، یک قدم به دانایی نزدیک‌تر شو.',
    };
  }
}
