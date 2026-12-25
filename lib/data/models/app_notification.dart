// ===== AppNotification (اعلان) model =====
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    this.read = false,
    this.isSample = true,
  });

  final String id;
  final String title;
  final String body;
  final DateTime timestamp;
  final bool read;
  final bool isSample;

  AppNotification copyWith({bool? read}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      timestamp: timestamp,
      read: read ?? this.read,
      isSample: isSample,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'timestamp': timestamp.toIso8601String(),
        'read': read,
        'isSample': isSample,
      };

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      read: (json['read'] as bool?) ?? false,
      isSample: (json['isSample'] as bool?) ?? true,
    );
  }
}
