// ===== SMS gateway configuration and logs (VIP 12) =====
// Parent notifications are only sent for APPROVED absences. The integration is
// provider-configurable and never pretends a message was delivered without a
// real provider response — a message is logged as "sent" only when a provider
// acknowledges it.

class SmsConfig {
  const SmsConfig({
    this.enabled = false,
    this.provider = 'kavenegar',
    this.apiKey = '',
    this.senderLine = '',
    this.template = 'دانش‌آموز {student} در درس {subject} مورخ {date} غایب بوده است.',
    this.phoneValidation = true,
  });

  final bool enabled;
  final String provider;
  final String apiKey;
  final String senderLine;
  final String template;
  final bool phoneValidation;

  bool get hasCredentials => apiKey.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'provider': provider,
        'apiKey': apiKey,
        'senderLine': senderLine,
        'template': template,
        'phoneValidation': phoneValidation,
      };

  factory SmsConfig.fromJson(Map<String, dynamic> json) {
    return SmsConfig(
      enabled: json['enabled'] as bool? ?? false,
      provider: json['provider'] as String? ?? 'kavenegar',
      apiKey: json['apiKey'] as String? ?? '',
      senderLine: json['senderLine'] as String? ?? '',
      template: json['template'] as String? ??
          'دانش‌آموز {student} در درس {subject} مورخ {date} غایب بوده است.',
      phoneValidation: json['phoneValidation'] as bool? ?? true,
    );
  }

  SmsConfig copyWith({
    bool? enabled,
    String? provider,
    String? apiKey,
    String? senderLine,
    String? template,
    bool? phoneValidation,
  }) =>
      SmsConfig(
        enabled: enabled ?? this.enabled,
        provider: provider ?? this.provider,
        apiKey: apiKey ?? this.apiKey,
        senderLine: senderLine ?? this.senderLine,
        template: template ?? this.template,
        phoneValidation: phoneValidation ?? this.phoneValidation,
      );
}

class SmsLog {
  const SmsLog({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.parentPhone,
    required this.message,
    required this.provider,
    required this.status,
    this.providerResponse,
    this.error,
    this.sentAt,
    this.attendanceId,
  });

  final String id;
  final String studentId;
  final String studentName;
  final String parentPhone;
  final String message;
  final String provider;
  final String status; // pending | sent | failed | skipped
  final String? providerResponse;
  final String? error;
  final String? sentAt;
  final String? attendanceId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'studentId': studentId,
        'studentName': studentName,
        'parentPhone': parentPhone,
        'message': message,
        'provider': provider,
        'status': status,
        'providerResponse': providerResponse,
        'error': error,
        'sentAt': sentAt,
        'attendanceId': attendanceId,
      };

  factory SmsLog.fromJson(Map<String, dynamic> json) {
    return SmsLog(
      id: json['id'] as String,
      studentId: json['studentId'] as String? ?? '',
      studentName: json['studentName'] as String? ?? '',
      parentPhone: json['parentPhone'] as String? ?? '',
      message: json['message'] as String? ?? '',
      provider: json['provider'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      providerResponse: json['providerResponse'] as String?,
      error: json['error'] as String?,
      sentAt: json['sentAt'] as String?,
      attendanceId: json['attendanceId'] as String?,
    );
  }
}
