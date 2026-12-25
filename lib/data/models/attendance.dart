// ===== Attendance model (VIP 12) =====
// Teacher-recorded attendance rows flow into a deputy approval workflow.
// A row is never considered final until a deputy approves it; parent SMS
// notifications are only sent for APPROVED absences.

class AttendanceStatus {
  static const String present = 'حاضر';
  static const String absent = 'غایب';
  static const String late = 'تأخیر';
  static const String justified = 'غیبت موجه';

  static const List<String> all = [present, absent, late, justified];

  static bool isValid(String? value) => all.contains(value);
}

class AttendanceApprovalState {
  static const String pending = 'در انتظار تأیید';
  static const String approved = 'تأیید شده';
  static const String rejected = 'رد شده';
  static const String correctionRequested = 'درخواست اصلاح';

  static const List<String> all = [pending, approved, rejected, correctionRequested];
}

class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.classId,
    required this.className,
    required this.teacherId,
    required this.teacherName,
    required this.schoolId,
    required this.date,
    required this.session,
    required this.subject,
    required this.status,
    required this.createdAt,
    this.approvalState = AttendanceApprovalState.pending,
    this.approvalNote,
    this.approvedBy,
    this.approvedAt,
    this.audit = const [],
  });

  final String id;
  final String studentId;
  final String studentName;
  final String classId;
  final String className;
  final String teacherId;
  final String teacherName;
  final String schoolId;

  /// ISO date string (yyyy-MM-dd).
  final String date;

  /// Academic period / lesson number.
  final String session;
  final String subject;
  final String status;
  final String createdAt;

  final String approvalState;
  final String? approvalNote;
  final String? approvedBy;
  final String? approvedAt;

  /// Ordered list of {at, by, action, note} audit entries.
  final List<Map<String, dynamic>> audit;

  bool get isAbsence =>
      status == AttendanceStatus.absent || status == AttendanceStatus.late;

  bool get isApproved => approvalState == AttendanceApprovalState.approved;

  Map<String, dynamic> toJson() => {
        'id': id,
        'studentId': studentId,
        'studentName': studentName,
        'classId': classId,
        'className': className,
        'teacherId': teacherId,
        'teacherName': teacherName,
        'schoolId': schoolId,
        'date': date,
        'session': session,
        'subject': subject,
        'status': status,
        'createdAt': createdAt,
        'approvalState': approvalState,
        'approvalNote': approvalNote,
        'approvedBy': approvedBy,
        'approvedAt': approvedAt,
        'audit': audit,
      };

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: json['id'] as String,
      studentId: json['studentId'] as String? ?? '',
      studentName: json['studentName'] as String? ?? '',
      classId: json['classId'] as String? ?? '',
      className: json['className'] as String? ?? '',
      teacherId: json['teacherId'] as String? ?? '',
      teacherName: json['teacherName'] as String? ?? '',
      schoolId: json['schoolId'] as String? ?? '',
      date: json['date'] as String? ?? '',
      session: json['session'] as String? ?? '',
      subject: json['subject'] as String? ?? '',
      status: AttendanceStatus.isValid(json['status']?.toString())
          ? json['status'].toString()
          : AttendanceStatus.present,
      createdAt: json['createdAt'] as String? ?? '',
      approvalState: json['approvalState'] as String? ??
          AttendanceApprovalState.pending,
      approvalNote: json['approvalNote'] as String?,
      approvedBy: json['approvedBy'] as String?,
      approvedAt: json['approvedAt'] as String?,
      audit: (json['audit'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
    );
  }

  AttendanceRecord copyWith({
    String? status,
    String? approvalState,
    String? approvalNote,
    String? approvedBy,
    String? approvedAt,
    List<Map<String, dynamic>>? audit,
  }) =>
      AttendanceRecord(
        id: id,
        studentId: studentId,
        studentName: studentName,
        classId: classId,
        className: className,
        teacherId: teacherId,
        teacherName: teacherName,
        schoolId: schoolId,
        date: date,
        session: session,
        subject: subject,
        status: status ?? this.status,
        createdAt: createdAt,
        approvalState: approvalState ?? this.approvalState,
        approvalNote: approvalNote ?? this.approvalNote,
        approvedBy: approvedBy ?? this.approvedBy,
        approvedAt: approvedAt ?? this.approvedAt,
        audit: audit ?? this.audit,
      );
}
