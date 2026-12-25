// ===== Task (تکلیف) model =====
// Locally stored homework/task. Persisted via SharedPreferences as JSON.
class Task {
  const Task({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.dueDate,
    this.description = '',
    this.done = false,
  });

  final String id;
  final String subjectId;
  final String title;
  final DateTime dueDate;
  final String description;
  final bool done;

  Task copyWith({
    String? title,
    String? subjectId,
    DateTime? dueDate,
    String? description,
    bool? done,
  }) {
    return Task(
      id: id,
      subjectId: subjectId ?? this.subjectId,
      title: title ?? this.title,
      dueDate: dueDate ?? this.dueDate,
      description: description ?? this.description,
      done: done ?? this.done,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'subjectId': subjectId,
        'title': title,
        'dueDate': dueDate.toIso8601String(),
        'description': description,
        'done': done,
      };

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as String,
      subjectId: json['subjectId'] as String,
      title: json['title'] as String,
      dueDate: DateTime.parse(json['dueDate'] as String),
      description: (json['description'] as String?) ?? '',
      done: (json['done'] as bool?) ?? false,
    );
  }
}
