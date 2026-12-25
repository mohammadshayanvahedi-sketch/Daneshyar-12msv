

// ===== Role authentication: PBKDF2 hashing, lockout, password change =====

import 'dart:convert';
import 'dart:typed_data';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';

class Pbkdf2 {
  const Pbkdf2._();

  static const int defaultIterations = 20000;
  static const int keyLength = 32;

  static List<int> deriveKey(
    String password,
    String salt,
    int iterations,
  ) {
    if (iterations < 1) {
      throw ArgumentError('Iterations must be positive.');
    }

    final hmac = Hmac(sha256, utf8.encode(password));
    final saltBytes = utf8.encode(salt);
    final result = <int>[];

    final blocks = (keyLength / 32).ceil();

    for (var block = 1; block <= blocks; block++) {
      final blockBytes = ByteData(4)..setUint32(0, block);

      var u = hmac.convert([
        ...saltBytes,
        ...blockBytes.buffer.asUint8List(0, 4),
      ]).bytes;

      final t = List<int>.from(u);

      for (var i = 1; i < iterations; i++) {
        u = hmac.convert(u).bytes;

        for (var j = 0; j < t.length; j++) {
          t[j] ^= u[j];
        }
      }

      result.addAll(t);
    }

    return result.take(keyLength).toList();
  }

  static String hash(
    String password,
    String salt, {
    int iterations = defaultIterations,
  }) {
    return base64Encode(
      deriveKey(password, salt, iterations),
    );
  }
}

class RoleAuthResult {
  const RoleAuthResult({
    required this.success,
    this.error,
    this.remainingAttempts,
    this.lockedSeconds,
  });

  final bool success;
  final String? error;
  final int? remainingAttempts;
  final int? lockedSeconds;

  bool get isLocked => (lockedSeconds ?? 0) > 0;
}

class RoleAuthService {
  static const String credentialsKey =
      'daneshyar_v11_role_credentials';

  static const String lockoutsKey =
      'daneshyar_v11_role_lockouts';

  static const int maxAttempts = 5;
  static const int lockoutSeconds = 300;
  static const int minPasswordLength = 6;

  static const int minIterations = 1000;
  static const int maxIterations = 200000;

  Future<SharedPreferences> get _prefs =>
      SharedPreferences.getInstance();

  // ----- Secure helpers -----

  String _generateSalt() {
    final random = math.Random.secure();

    final bytes = List<int>.generate(
      32,
      (_) => random.nextInt(256),
    );

    return base64Encode(bytes);
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;

    var difference = 0;

    for (var i = 0; i < a.length; i++) {
      difference |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }

    return difference == 0;
  }

  // ----- Credential storage -----

  Future<Map<String, dynamic>> _readCredentials() async {
    final prefs = await _prefs;
    final raw = prefs.getString(credentialsKey);

    if (raw == null || raw.isEmpty) return {};

    try {
      final decoded = jsonDecode(raw);

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }

      return {};
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeCredentials(
    Map<String, dynamic> data,
  ) async {
    final prefs = await _prefs;

    final saved = await prefs.setString(
      credentialsKey,
      jsonEncode(data),
    );

    if (!saved) {
      throw StateError('ذخیره اطلاعات احراز هویت انجام نشد.');
    }
  }

  Future<Map<String, dynamic>> _readLockouts() async {
    final prefs = await _prefs;
    final raw = prefs.getString(lockoutsKey);

    if (raw == null || raw.isEmpty) return {};

    try {
      final decoded = jsonDecode(raw);

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }

      return {};
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLockouts(
    Map<String, dynamic> data,
  ) async {
    final prefs = await _prefs;

    await prefs.setString(
      lockoutsKey,
      jsonEncode(data),
    );
  }

  Future<Map<String, dynamic>?> _credentialFor(
    String role,
  ) async {
    final credentials = await _readCredentials();
    final entry = credentials[role];

    return entry is Map
        ? Map<String, dynamic>.from(entry)
        : null;
  }

  Future<void> _storeCredential(
    String role,
    String password,
  ) async {
    final credentials = await _readCredentials();

    final salt = _generateSalt();

    credentials[role] = <String, dynamic>{
      'salt': salt,
      'hash': Pbkdf2.hash(password, salt),
      'iterations': Pbkdf2.defaultIterations,
      'updatedAt': DateTime.now().toIso8601String(),
    };

    await _writeCredentials(credentials);
  }

  // ----- Lockout -----

  Future<RoleAuthResult> _registerFailure(
    String role,
  ) async {
    final lockouts = await _readLockouts();

    final entry = lockouts[role];

    final map = entry is Map
        ? Map<String, dynamic>.from(entry)
        : <String, dynamic>{};

    final failed =
        ((map['failed'] as num?) ?? 0).toInt() + 1;

    if (failed >= maxAttempts) {
      final lockedUntil = DateTime.now().add(
        const Duration(seconds: lockoutSeconds),
      );

      map['failed'] = failed;
      map['lockedUntil'] = lockedUntil.toIso8601String();

      lockouts[role] = map;

      await _writeLockouts(lockouts);

      return const RoleAuthResult(
        success: false,
        error: 'تعداد تلاش‌های ناموفق بیش از حد مجاز بود. '
            '$lockoutSeconds ثانیه دیگر دوباره تلاش کنید.',
        lockedSeconds: lockoutSeconds,
      );
    }

    map['failed'] = failed;
    lockouts[role] = map;

    await _writeLockouts(lockouts);

    return RoleAuthResult(
      success: false,
      error: 'رمز ورود نادرست است.',
      remainingAttempts: maxAttempts - failed,
    );
  }

  Future<void> _registerSuccess(String role) async {
    final lockouts = await _readLockouts();

    if (lockouts.containsKey(role)) {
      lockouts.remove(role);
      await _writeLockouts(lockouts);
    }
  }

  Future<int> _lockedSecondsLeft(String role) async {
    final lockouts = await _readLockouts();

    final entry = lockouts[role];

    if (entry is! Map) return 0;

    final until = DateTime.tryParse(
      (entry['lockedUntil'] ?? '').toString(),
    );

    if (until == null) return 0;

    final left = until.difference(DateTime.now()).inSeconds;

    if (left > 0) return left;

    // Clear expired lockout and reset failed attempts.
    lockouts.remove(role);
    await _writeLockouts(lockouts);

    return 0;
  }

  // ----- Public API -----

  Future<RoleAuthResult> verify(
    String role,
    String password,
  ) async {
    final lockedFor = await _lockedSecondsLeft(role);

    if (lockedFor > 0) {
      return RoleAuthResult(
        success: false,
        error: 'این نقش موقتاً قفل شده است. '
            '$lockedFor ثانیه دیگر تلاش کنید.',
        lockedSeconds: lockedFor,
      );
    }

    final credential = await _credentialFor(role);
    final candidate = password.trim();

    if (credential != null) {
      final salt = credential['salt']?.toString() ?? '';
      final savedHash = credential['hash']?.toString() ?? '';

      final iterations =
          ((credential['iterations'] as num?) ??
                  Pbkdf2.defaultIterations)
              .toInt();

      if (salt.isNotEmpty &&
          savedHash.isNotEmpty &&
          iterations >= minIterations &&
          iterations <= maxIterations) {
        final calculatedHash = Pbkdf2.hash(
          candidate,
          salt,
          iterations: iterations,
        );

        if (_constantTimeEquals(savedHash, calculatedHash)) {
          await _registerSuccess(role);

          return const RoleAuthResult(success: true);
        }
      }

      return _registerFailure(role);
    }

    // Legacy migration from v10.
    final legacy = AppConstants.demoRolePasswords[role];

    if (legacy != null && candidate == legacy) {
      await _storeCredential(role, candidate);
      await _registerSuccess(role);

      return const RoleAuthResult(success: true);
    }

    return _registerFailure(role);
  }

  // ----- Password change -----

  Future<RoleAuthResult> changePassword(
    String role,
    String currentPassword,
    String newPassword,
  ) async {
    final verification = await verify(
      role,
      currentPassword,
    );

    if (!verification.success) {
      return const RoleAuthResult(
        success: false,
        error: 'رمز فعلی نادرست است.',
      );
    }

    final error = validateNewPassword(newPassword);

    if (error != null) {
      return RoleAuthResult(
        success: false,
        error: error,
      );
    }

    await _storeCredential(
      role,
      newPassword.trim(),
    );

    await _registerSuccess(role);

    return const RoleAuthResult(success: true);
  }

  // ----- Password reset -----

  Future<RoleAuthResult> resetToDefault({
    required String targetRole,
    required String organizationManagerPassword,
  }) async {
    final auth = await verify(
      'organization_manager',
      organizationManagerPassword,
    );

    if (!auth.success) {
      return const RoleAuthResult(
        success: false,
        error: 'رمز مدیر مجموعه نادرست است.',
      );
    }

    if (!AppConstants.demoRolePasswords.containsKey(targetRole)) {
      return const RoleAuthResult(
        success: false,
        error: 'نقش هدف برای بازنشانی معتبر نیست.',
      );
    }

    final legacy =
        AppConstants.demoRolePasswords[targetRole]!;

    await _storeCredential(targetRole, legacy);

    await _registerSuccess(targetRole);

    return const RoleAuthResult(success: true);
  }

  // ----- Legacy status -----

  Future<bool> usesLegacyPassword(String role) async {
    return await _credentialFor(role) == null;
  }

  // ----- Password validation -----

  String? validateNewPassword(String password) {
    final value = password.trim();

    if (value.length < minPasswordLength) {
      return 'رمز جدید باید حداقل '
          '$minPasswordLength کاراکتر باشد.';
    }

    if (AppConstants.demoRolePasswords.values.contains(value)) {
      return 'رمز جدید نباید همان رمز آزمایشی پیش‌فرض باشد.';
    }

    return null;
  }
}
