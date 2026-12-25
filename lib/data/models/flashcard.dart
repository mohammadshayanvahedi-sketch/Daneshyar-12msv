// ===== Flashcard (فلش‌کارت) model =====
class Flashcard {
  const Flashcard({
    required this.id,
    required this.subjectId,
    required this.front,
    required this.back,
  });

  final String id;
  final String subjectId;
  final String front;
  final String back;

  Map<String, dynamic> toJson() => {
        'id': id,
        'subjectId': subjectId,
        'front': front,
        'back': back,
      };

  factory Flashcard.fromJson(Map<String, dynamic> json) {
    return Flashcard(
      id: json['id'] as String,
      subjectId: json['subjectId'] as String,
      front: json['front'] as String,
      back: json['back'] as String,
    );
  }
}
