// ===== Locally managed learning content =====
// Content is authored in the offline admin panel and stored on this device.
class LearningContent {
  const LearningContent({
    required this.id,
    required this.subjectId,
    required this.type,
    required this.title,
    required this.body,
    this.chapterNumber,
    this.pageNumber,
    this.pageImagePath,
    this.attachmentPath,
    this.attachmentName,
    this.lessonTitle,
    this.classId,
    this.allClassesInGradeTrack = false,
    this.term,
    required this.updatedAt,
  });

  final String id;
  final String subjectId;
  // Supported values: lesson, note, question.
  final String type;
  final String title;
  final String body;
  final int? chapterNumber;
  /// Optional printed page number within the textbook or handout.
  final int? pageNumber;
  /// App-private copied image of a textbook page, if attached.
  final String? pageImagePath;
  /// Optional app-private PDF or document attachment.
  final String? attachmentPath;
  final String? attachmentName;
  /// Exact lesson title within the selected chapter, when applicable.
  final String? lessonTitle;
  /// Optional exact classroom scope. Unscoped legacy content is hidden from students.
  final String? classId;
  /// When true, the resource is shared with every classroom in its subject's grade and track.
  final bool allClassesInGradeTrack;
  /// Optional exam term for sample-question resources.
  final String? term;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'subjectId': subjectId,
        'type': type,
        'title': title,
        'body': body,
        'chapterNumber': chapterNumber,
        'pageNumber': pageNumber,
        'pageImagePath': pageImagePath,
        'attachmentPath': attachmentPath,
        'attachmentName': attachmentName,
        'lessonTitle': lessonTitle,
        'classId': classId,
        'allClassesInGradeTrack': allClassesInGradeTrack,
        'term': term,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory LearningContent.fromJson(Map<String, dynamic> json) {
    return LearningContent(
      id: json['id'] as String,
      subjectId: json['subjectId'] as String,
      type: json['type'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      chapterNumber: json['chapterNumber'] as int?,
      pageNumber: json['pageNumber'] as int?,
      pageImagePath: json['pageImagePath'] as String?,
      attachmentPath: json['attachmentPath'] as String?,
      attachmentName: json['attachmentName'] as String?,
      lessonTitle: json['lessonTitle'] as String?,
      classId: json['classId'] as String?,
      allClassesInGradeTrack: json['allClassesInGradeTrack'] as bool? ?? false,
      term: json['term'] as String?,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  LearningContent copyWith({
    String? subjectId,
    String? type,
    String? title,
    String? body,
    int? chapterNumber,
    bool clearChapter = false,
    int? pageNumber,
    bool clearPageNumber = false,
    String? pageImagePath,
    bool clearPageImage = false,
    String? attachmentPath,
    bool clearAttachment = false,
    String? attachmentName,
    String? lessonTitle,
    bool clearLesson = false,
    String? classId,
    bool clearClass = false,
    bool? allClassesInGradeTrack,
    String? term,
    bool clearTerm = false,
  }) =>
      LearningContent(
        id: id,
        subjectId: subjectId ?? this.subjectId,
        type: type ?? this.type,
        title: title ?? this.title,
        body: body ?? this.body,
        chapterNumber: clearChapter ? null : (chapterNumber ?? this.chapterNumber),
        pageNumber: clearPageNumber ? null : (pageNumber ?? this.pageNumber),
        pageImagePath: clearPageImage ? null : (pageImagePath ?? this.pageImagePath),
        attachmentPath: clearAttachment ? null : (attachmentPath ?? this.attachmentPath),
        attachmentName: clearAttachment ? null : (attachmentName ?? this.attachmentName),
        lessonTitle: clearLesson ? null : (lessonTitle ?? this.lessonTitle),
        classId: clearClass ? null : (classId ?? this.classId),
        allClassesInGradeTrack: allClassesInGradeTrack ?? this.allClassesInGradeTrack,
        term: clearTerm ? null : (term ?? this.term),
        updatedAt: DateTime.now(),
      );
}

extension LearningContentTypeLabel on String {
  String get learningContentLabel {
    switch (this) {
      case 'lesson':
        return 'متن درس';
      case 'note':
        return 'جزوه';
      case 'question':
        return 'نمونه سؤال';
      default:
        return 'محتوای آموزشی';
    }
  }
}
