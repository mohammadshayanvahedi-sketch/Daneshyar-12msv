// ===== Teacher account model (VIP 12) =====
// Teacher records are local to this device. A manager-issued personnel code
// identifies one teacher; per-teacher permissions and class assignments are
// persisted with the account.
class TeacherAccount {
  const TeacherAccount({
    required this.id,
    required this.name,
    required this.username,
    this.lastName = '',
    this.salt = '',
    this.passwordHash = '',
    this.personnelCode,
    this.phone,
    this.photoPath = '',
    this.subject,
    this.classes = const [],
    this.grades = const [],
    this.tracks = const [],
    this.schedule = const [],
    this.permissions = const [],
    this.status = 'فعال',
    this.createdAt,
  });

  final String id;
  /// First name for newly invited teachers; legacy records may contain a full name.
  final String name;
  final String lastName;
  final String username;
  final String salt;
  final String passwordHash;
  final String? personnelCode;
  final String? phone;
  final String photoPath;
  final String? subject;
  final List<String> classes;
  final List<String> grades;
  final List<String> tracks;
  final List<Map<String, dynamic>> schedule;
  final List<String> permissions;
  final String status;
  final String? createdAt;

  String get fullName => [name.trim(), lastName.trim()]
      .where((part) => part.isNotEmpty).join(' ');
  bool get isActive => status == 'فعال';
  bool get isPending => status == 'در انتظار ثبت‌نام';

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'lastName': lastName,
    'username': username,
    'salt': salt,
    'passwordHash': passwordHash,
    'personnelCode': personnelCode,
    'phone': phone,
    'photoPath': photoPath,
    'subject': subject,
    'classes': classes,
    'grades': grades,
    'tracks': tracks,
    'schedule': schedule,
    'permissions': permissions,
    'status': status,
    'createdAt': createdAt,
  };

  factory TeacherAccount.fromJson(Map<String, dynamic> json) {
    return TeacherAccount(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      username: json['username'] as String? ?? '',
      salt: json['salt'] as String? ?? '',
      passwordHash: json['passwordHash'] as String? ?? '',
      personnelCode: json['personnelCode'] as String?,
      phone: json['phone'] as String?,
      photoPath: json['photoPath'] as String? ?? '',
      subject: json['subject'] as String?,
      classes: (json['classes'] as List? ?? const []).whereType<String>().toList(),
      grades: (json['grades'] as List? ?? const []).whereType<String>().toList(),
      tracks: (json['tracks'] as List? ?? const []).whereType<String>().toList(),
      schedule: (json['schedule'] as List? ?? const [])
          .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(),
      permissions: (json['permissions'] as List? ?? const []).whereType<String>().toList(),
      status: json['status'] as String? ?? 'فعال',
      createdAt: json['createdAt'] as String?,
    );
  }

  TeacherAccount copyWith({
    String? name,
    String? lastName,
    String? username,
    String? phone,
    String? personnelCode,
    String? photoPath,
    String? subject,
    List<String>? classes,
    List<String>? grades,
    List<String>? tracks,
    List<Map<String, dynamic>>? schedule,
    List<String>? permissions,
    String? status,
  }) => TeacherAccount(
    id: id,
    name: name ?? this.name,
    lastName: lastName ?? this.lastName,
    username: username ?? this.username,
    salt: salt,
    passwordHash: passwordHash,
    personnelCode: personnelCode ?? this.personnelCode,
    phone: phone ?? this.phone,
    photoPath: photoPath ?? this.photoPath,
    subject: subject ?? this.subject,
    classes: classes ?? this.classes,
    grades: grades ?? this.grades,
    tracks: tracks ?? this.tracks,
    schedule: schedule ?? this.schedule,
    permissions: permissions ?? this.permissions,
    status: status ?? this.status,
    createdAt: createdAt,
  );
}
