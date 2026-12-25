// ===== Extended student profile model (VIP 12) =====
// Adds academic profile fields (grade, track, school, class, student id,
// parent/guardian info, enrollment status) on top of the existing lightweight
// offline profile. Existing accounts remain fully compatible: every new field
// is optional and omitted for legacy profiles.

import 'curriculum.dart';

class StudentProfile {
  const StudentProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.username,
    this.salt = '',
    this.passwordHash = '',
    this.photoPath = '',
    this.studentNumber,
    this.school,
    this.classroom,
    this.grade,
    this.track,
    this.academicYear,
    this.parentName,
    this.parentPhone,
    this.studentPhone,
    this.enrollmentStatus = 'فعال',
    this.accountStatus = 'فعال',
    this.createdAt,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String username;
  final String salt;
  final String passwordHash;
  final String photoPath;

  // Academic profile
  final String? studentNumber;
  final String? school;
  final String? classroom;
  final AcademicGrade? grade;
  final AcademicTrack? track;
  final String? academicYear;
  final String? parentName;
  final String? parentPhone;
  final String? studentPhone;
  final String enrollmentStatus;
  final String accountStatus;
  final String? createdAt;

  String get fullName => '$firstName $lastName';
  String get displayName => fullName.trim().isEmpty ? username : fullName.trim();

  bool get hasAcademicProfile => grade != null && track != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'firstName': firstName,
        'lastName': lastName,
        'username': username,
        'salt': salt,
        'passwordHash': passwordHash,
        'photoPath': photoPath,
        'studentNumber': studentNumber,
        'school': school,
        'classroom': classroom,
        'grade': grade?.number,
        'track': track?.id,
        'academicYear': academicYear,
        'parentName': parentName,
        'parentPhone': parentPhone,
        'studentPhone': studentPhone,
        'enrollmentStatus': enrollmentStatus,
        'accountStatus': accountStatus,
        'createdAt': createdAt,
      };

  factory StudentProfile.fromJson(Map<String, dynamic> json) {
    return StudentProfile(
      id: json['id'] as String,
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      username: json['username'] as String? ?? '',
      salt: json['salt'] as String? ?? '',
      passwordHash: json['passwordHash'] as String? ?? '',
      photoPath: json['photoPath'] as String? ?? '',
      studentNumber: json['studentNumber'] as String?,
      school: json['school'] as String?,
      classroom: json['classroom'] as String?,
      grade: _gradeFromJson(json['grade']),
      track: _trackFromJson(json['track']),
      academicYear: json['academicYear'] as String?,
      parentName: json['parentName'] as String?,
      parentPhone: json['parentPhone'] as String?,
      studentPhone: json['studentPhone'] as String?,
      enrollmentStatus: json['enrollmentStatus'] as String? ?? 'فعال',
      accountStatus: json['accountStatus'] as String? ?? 'فعال',
      createdAt: json['createdAt'] as String?,
    );
  }

  static AcademicGrade? _gradeFromJson(Object? value) {
    if (value is int) {
      return switch (value) {
        11 => AcademicGrade.grade11,
        12 => AcademicGrade.grade12,
        _ => AcademicGrade.grade10,
      };
    }
    if (value is String) {
      return AcademicGradeX.fromId(value);
    }
    return null;
  }

  static AcademicTrack? _trackFromJson(Object? value) {
    if (value is String) {
      return AcademicTrackX.fromId(value);
    }
    return null;
  }

  StudentProfile copyWith({
    String? firstName,
    String? lastName,
    String? photoPath,
    String? studentNumber,
    String? school,
    String? classroom,
    AcademicGrade? grade,
    AcademicTrack? track,
    String? academicYear,
    String? parentName,
    String? parentPhone,
    String? studentPhone,
    String? enrollmentStatus,
    String? accountStatus,
    bool clearGrade = false,
    bool clearTrack = false,
  }) =>
      StudentProfile(
        id: id,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        username: username,
        salt: salt,
        passwordHash: passwordHash,
        photoPath: photoPath ?? this.photoPath,
        studentNumber: studentNumber ?? this.studentNumber,
        school: school ?? this.school,
        classroom: classroom ?? this.classroom,
        grade: clearGrade ? null : (grade ?? this.grade),
        track: clearTrack ? null : (track ?? this.track),
        academicYear: academicYear ?? this.academicYear,
        parentName: parentName ?? this.parentName,
        parentPhone: parentPhone ?? this.parentPhone,
        studentPhone: studentPhone ?? this.studentPhone,
        enrollmentStatus: enrollmentStatus ?? this.enrollmentStatus,
        accountStatus: accountStatus ?? this.accountStatus,
        createdAt: createdAt,
      );
}
