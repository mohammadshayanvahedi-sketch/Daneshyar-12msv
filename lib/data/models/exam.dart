class ExamQuestion {
  const ExamQuestion({
    required this.id,
    required this.text,
    required this.options,
    required this.correctIndex,
    this.imagePath,
  });
  final String id, text;
  final List<String> options;
  final int correctIndex;
  final String? imagePath;

  Map<String, dynamic> toJson() => {
    'id': id, 'text': text, 'options': options,
    'correctIndex': correctIndex, 'imagePath': imagePath,
  };

  factory ExamQuestion.fromJson(Map<String, dynamic> j) => ExamQuestion(
    id: j['id'] as String,
    text: j['text'] as String,
    options: (j['options'] as List).map((e) => e.toString()).toList(),
    correctIndex: (j['correctIndex'] as num).toInt(),
    imagePath: j['imagePath'] as String?,
  );
}

class Exam {
  const Exam({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.questions,
    this.chapter = '',
    this.isSample = false,
    this.grade = 10,
    this.track = 'experimental',
    this.term = 'اول',
  });
  final String id, subjectId, title, chapter;
  final List<ExamQuestion> questions;
  final bool isSample;
  final int grade;
  final String track;
  final String term;

  Map<String, dynamic> toJson() => {
    'id': id, 'subjectId': subjectId, 'title': title,
    'chapter': chapter, 'isSample': isSample,
    'grade': grade, 'track': track, 'term': term,
    'questions': questions.map((q) => q.toJson()).toList(),
  };

  factory Exam.fromJson(Map<String, dynamic> j) => Exam(
    id: j['id'] as String,
    subjectId: j['subjectId'] as String,
    title: j['title'] as String,
    chapter: j['chapter'] as String? ?? '',
    isSample: j['isSample'] as bool? ?? false,
    grade: (j['grade'] as num?)?.toInt() ?? 10,
    track: j['track'] as String? ?? 'experimental',
    term: j['term'] as String? ?? 'اول',
    questions: (j['questions'] as List).map(
      (q) => ExamQuestion.fromJson(Map<String, dynamic>.from(q as Map)),
    ).toList(),
  );
}
