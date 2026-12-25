// ===== Deputy personnel account (VIP 12) =====
// Stored separately from teacher accounts; each deputy has an independent
// manager-issued personnel code, username, class scope and permissions.
class DeputyAccount {
  const DeputyAccount({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.personnelCode,
    this.phone,
    this.classes = const [],
    this.permissions = const [],
    this.status = 'در انتظار ثبت‌نام',
    this.createdAt,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String username;
  final String personnelCode;
  final String? phone;
  final List<String> classes;
  final List<String> permissions;
  final String status;
  final String? createdAt;

  String get fullName => '${firstName.trim()} ${lastName.trim()}'.trim();
  bool get isActive => status == 'فعال';
  bool get isPending => status == 'در انتظار ثبت‌نام';

  Map<String, dynamic> toJson() => {
    'id': id,
    'firstName': firstName,
    'lastName': lastName,
    'username': username,
    'personnelCode': personnelCode,
    'phone': phone,
    'classes': classes,
    'permissions': permissions,
    'status': status,
    'createdAt': createdAt,
  };

  factory DeputyAccount.fromJson(Map<String, dynamic> json) => DeputyAccount(
    id: json['id'] as String,
    firstName: json['firstName'] as String? ?? '',
    lastName: json['lastName'] as String? ?? '',
    username: json['username'] as String? ?? '',
    personnelCode: json['personnelCode'] as String? ?? '',
    phone: json['phone'] as String?,
    classes: (json['classes'] as List? ?? const []).whereType<String>().toList(),
    permissions: (json['permissions'] as List? ?? const []).whereType<String>().toList(),
    status: json['status'] as String? ?? 'در انتظار ثبت‌نام',
    createdAt: json['createdAt'] as String?,
  );

  DeputyAccount copyWith({
    String? firstName,
    String? lastName,
    String? username,
    String? personnelCode,
    String? phone,
    List<String>? classes,
    List<String>? permissions,
    String? status,
  }) => DeputyAccount(
    id: id,
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    username: username ?? this.username,
    personnelCode: personnelCode ?? this.personnelCode,
    phone: phone ?? this.phone,
    classes: classes ?? this.classes,
    permissions: permissions ?? this.permissions,
    status: status ?? this.status,
    createdAt: createdAt,
  );
}
