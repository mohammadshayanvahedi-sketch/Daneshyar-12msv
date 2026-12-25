import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BackupService {
  static const String _format = 'daneshyar_backup';
  static const int _schemaVersion = 1;
  static const Set<String> _excludedKeys = {'role'};

  Future<bool> exportBackup() async {
    final prefs = await SharedPreferences.getInstance();
    final values = <String, dynamic>{};
    for (final key in prefs.getKeys()) {
      if (_excludedKeys.contains(key)) continue;
      final value = prefs.get(key);
      if (value is String || value is bool || value is int || value is double) {
        values[key] = value;
      } else if (value is List<String>) {
        values[key] = value;
      }
    }

    final payload = <String, dynamic>{
      'format': _format,
      'schemaVersion': _schemaVersion,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'app': 'دانش‌یار',
      'data': values,
    };
    final bytes = Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(payload)),
    );
    final result = await FilePicker.platform.saveFile(
      dialogTitle: 'ذخیره نسخه پشتیبان دانش‌یار',
      fileName: 'daneshyar-backup-${DateTime.now().toIso8601String().substring(0, 10)}.json',
      type: FileType.custom,
      allowedExtensions: const ['json'],
      bytes: bytes,
    );
    return result != null;
  }

  Future<int> restoreBackup() async {
    final selection = await FilePicker.platform.pickFiles(
      dialogTitle: 'انتخاب نسخه پشتیبان دانش‌یار',
      type: FileType.custom,
      allowedExtensions: const ['json'],
      withData: true,
      allowMultiple: false,
    );
    if (selection == null || selection.files.isEmpty) return 0;

    final bytes = selection.files.single.bytes;
    if (bytes == null || bytes.isEmpty) {
      throw const FormatException('محتوای فایل پشتیبان قابل خواندن نیست.');
    }

    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != _format ||
        decoded['schemaVersion'] != _schemaVersion ||
        decoded['data'] is! Map) {
      throw const FormatException('ساختار فایل پشتیبان دانش‌یار معتبر نیست.');
    }

    // Validate the entire payload before changing any local preference.
    final rawData = decoded['data'] as Map;
    final values = <String, Object>{};
    for (final entry in rawData.entries) {
      final key = entry.key;
      final value = entry.value;
      if (key is! String || key.isEmpty || key.length > 200) {
        throw const FormatException('یکی از کلیدهای فایل پشتیبان معتبر نیست.');
      }
      if (_excludedKeys.contains(key)) continue;
      if (value is String || value is bool || value is int || value is double) {
        values[key] = value;
      } else if (value is List && value.every((item) => item is String)) {
        values[key] = value.cast<String>();
      } else {
        throw FormatException('نوع داده برای کلید «$key» پشتیبانی نمی‌شود.');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final previous = <String, Object?>{
      for (final key in values.keys) key: prefs.get(key),
    };
    final existed = <String>{
      for (final key in values.keys)
        if (prefs.containsKey(key)) key,
    };

    try {
      for (final entry in values.entries) {
        final value = entry.value;
        bool saved;
        if (value is String) {
          saved = await prefs.setString(entry.key, value);
        } else if (value is bool) {
          saved = await prefs.setBool(entry.key, value);
        } else if (value is int) {
          saved = await prefs.setInt(entry.key, value);
        } else if (value is double) {
          saved = await prefs.setDouble(entry.key, value);
        } else if (value is List<String>) {
          saved = await prefs.setStringList(entry.key, value);
        } else {
          throw StateError('نوع داده پشتیبانی نمی‌شود.');
        }
        if (!saved) throw StateError('ذخیره کلید «${entry.key}» ناموفق بود.');
      }
    } catch (_) {
      // Roll back keys already changed if any write fails.
      for (final entry in previous.entries) {
        final oldValue = entry.value;
        if (!existed.contains(entry.key)) {
          await prefs.remove(entry.key);
        } else if (oldValue is String) {
          await prefs.setString(entry.key, oldValue);
        } else if (oldValue is bool) {
          await prefs.setBool(entry.key, oldValue);
        } else if (oldValue is int) {
          await prefs.setInt(entry.key, oldValue);
        } else if (oldValue is double) {
          await prefs.setDouble(entry.key, oldValue);
        } else if (oldValue is List<String>) {
          await prefs.setStringList(entry.key, oldValue);
        }
      }
      rethrow;
    }
    return values.length;
  }

}
