import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class AuditLogService {
  static const String storageKey = 'daneshyar_v10_audit_log';
  static const int maxEntries = 500;

  Future<void> record({
    required String action,
    required String entity,
    String recordId = '',
    String actorRole = '',
    String actorName = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    var entries = <Map<String, dynamic>>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          entries = decoded.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
        }
      } catch (_) {
        // A corrupt audit log must not prevent the primary operation from working.
      }
    }
    entries.insert(0, {
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'action': action,
      'entity': entity,
      'recordId': recordId,
      'actorRole': actorRole,
      'actorName': actorName,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
    if (entries.length > maxEntries) {
      entries = entries.take(maxEntries).toList();
    }
    try {
      await prefs.setString(storageKey, jsonEncode(entries));
    } catch (_) {
      // Audit logging is best-effort and must not break the main workflow.
    }
  }

  Future<List<Map<String, dynamic>>> readLatest({int limit = 100}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .take(limit.clamp(1, maxEntries).toInt())
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
    } catch (_) {
      return [];
    }
  }
}
