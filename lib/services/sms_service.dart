// ===== SMS notification service (VIP 12) =====
// Sends parent notifications ONLY for APPROVED absences. The integration is
// provider-configurable; without credentials it marks the message as
// "skipped" (awaiting external credentials) and never pretends it was sent.
// A message is logged as "sent" only when a provider acknowledges it.
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../data/models/attendance.dart';
import '../data/models/sms.dart';
import '../data/models/student_profile.dart';
import 'persian_text.dart';
import 'v12_storage_service.dart';

class SmsService {
  SmsService(this._v12);

  final V12StorageService _v12;

  Future<SmsResult> notifyParentOfAbsence({
    required AttendanceRecord attendance,
    required StudentProfile? student,
  }) async {
    final config = await _v12.readSmsConfig();

    // 1. Only approved absences may trigger notifications.
    if (!attendance.isApproved) {
      return const SmsResult(
        status: 'skipped',
        detail: 'غیبت هنوز تأیید نشده است؛ پیامکی ارسال نشد.',
      );
    }

    // 2. Duplicate prevention.
    if (await _v12.hasSmsForAttendance(attendance.id)) {
      return const SmsResult(
        status: 'skipped',
        detail: 'برای این غیبت قبلاً پیامک ثبت شده است.',
      );
    }

    // 3. Parent phone.
    final parentPhone = student?.parentPhone ?? '';
    if (config.phoneValidation && !PersianText.isValidIranianPhone(parentPhone)) {
      await _log(config, attendance, parentPhone, 'شماره تلفن والد معتبر نیست.', 'failed');
      return const SmsResult(
        status: 'failed',
        detail: 'شماره تلفن والد معتبر نیست.',
      );
    }

    // 4. Message template.
    final message = config.template
        .replaceAll('{student}', attendance.studentName)
        .replaceAll('{subject}', attendance.subject)
        .replaceAll('{date}', attendance.date)
        .replaceAll('{class}', attendance.className);

    // 5. Provider call (only when credentials exist).
    if (!config.hasCredentials || !config.enabled) {
      await _log(config, attendance, parentPhone, message, 'skipped');
      return const SmsResult(
        status: 'skipped',
        detail: 'تنظیمات پیامک در انتظار اعتبارنامه خارجی است.',
      );
    }

    try {
      final response = await _sendToProvider(config, parentPhone, message);
      final body = response.body;
      final ok = response.statusCode >= 200 && response.statusCode < 300;
      await _log(
        config,
        attendance,
        parentPhone,
        message,
        ok ? 'sent' : 'failed',
        providerResponse: body,
        error: ok ? null : 'HTTP ${response.statusCode}',
      );
      return SmsResult(
        status: ok ? 'sent' : 'failed',
        detail: ok ? 'پیامک ارسال شد.' : 'ارسال پیامک ناموفق بود.',
      );
    } catch (e) {
      await _log(config, attendance, parentPhone, message, 'failed', error: e.toString());
      return SmsResult(status: 'failed', detail: 'خطا در ارسال پیامک: $e');
    }
  }

  Future<http.Response> _sendToProvider(
    SmsConfig config,
    String phone,
    String message,
  ) async {
    final normalizedPhone = PersianText.normalizePhone(phone);
    switch (config.provider) {
      case 'kavenegar':
        final url = Uri.parse(
          'https://api.kavenegar.com/v1/${config.apiKey}/sms/send.json',
        );
        return http.post(
          url,
          body: {
            'receptor': normalizedPhone,
            'message': message,
            'sender': config.senderLine,
          },
        );
      case 'smsir':
        final url = Uri.parse('https://api.sms.ir/v1/send');
        return http.post(
          url,
          headers: {'x-api-key': config.apiKey},
          body: jsonEncode({
            'mobile': normalizedPhone,
            'message': message,
            'lineNumber': config.senderLine,
          }),
        );
      default:
        throw StateError('پروایدر پیامک پشتیبانی نشده: ${config.provider}');
    }
  }

  Future<void> _log(
    SmsConfig config,
    AttendanceRecord attendance,
    String phone,
    String message,
    String status, {
    String? providerResponse,
    String? error,
  }) async {
    await _v12.addSmsLog(SmsLog(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      studentId: attendance.studentId,
      studentName: attendance.studentName,
      parentPhone: phone,
      message: message,
      provider: config.provider,
      status: status,
      providerResponse: providerResponse,
      error: error,
      sentAt: status == 'sent' ? DateTime.now().toIso8601String() : null,
      attendanceId: attendance.id,
    ));
  }
}

class SmsResult {
  const SmsResult({required this.status, required this.detail});
  final String status; // sent | failed | skipped
  final String detail;
}
