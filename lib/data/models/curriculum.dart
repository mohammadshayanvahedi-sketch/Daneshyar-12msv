
// ===== National curriculum model (VIP 12) =====
import 'package:flutter/material.dart';

// Data-driven model for the complete Iranian high-school curriculum:
// grades 10, 11, 12 x three academic tracks.
//
// Every record carries a verified flag.
// Unconfirmed curriculum information must never be presented as official.

enum AcademicGrade { grade10, grade11, grade12 }

extension AcademicGradeX on AcademicGrade {
  int get number => switch (this) {
        AcademicGrade.grade10 => 10,
        AcademicGrade.grade11 => 11,
        AcademicGrade.grade12 => 12,
      };

  String get title => switch (this) {
        AcademicGrade.grade10 => 'دهم',
        AcademicGrade.grade11 => 'یازدهم',
        AcademicGrade.grade12 => 'دوازدهم',
      };

  String get label => 'پایه $title';

  String get id => 'grade_$number';

  // Parse stored curriculum grade IDs.
  // Unknown or missing IDs safely default to grade 10.
  static AcademicGrade fromId(String id) {
    switch (id.trim().toLowerCase()) {
      case 'grade_10':
      case '10':
      case 'grade10':
        return AcademicGrade.grade10;

      case 'grade_11':
      case '11':
      case 'grade11':
        return AcademicGrade.grade11;

      case 'grade_12':
      case '12':
      case 'grade12':
        return AcademicGrade.grade12;

      default:
        return AcademicGrade.grade10;
    }
  }
}

enum AcademicTrack { experimental, math, humanities }

extension AcademicTrackX on AcademicTrack {
  String get id => switch (this) {
        AcademicTrack.experimental => 'experimental',
        AcademicTrack.math => 'math',
        AcademicTrack.humanities => 'humanities',
      };

  String get title => switch (this) {
        AcademicTrack.experimental => 'علوم تجربی',
        AcademicTrack.math => 'ریاضی و فیزیک',
        AcademicTrack.humanities => 'علوم انسانی',
      };

  String get shortTitle => switch (this) {
        AcademicTrack.experimental => 'تجربی',
        AcademicTrack.math => 'ریاضی',
        AcademicTrack.humanities => 'انسانی',
      };

  IconData get icon => switch (this) {
        AcademicTrack.experimental => Icons.biotech_rounded,
        AcademicTrack.math => Icons.functions_rounded,
        AcademicTrack.humanities => Icons.menu_book_rounded,
      };

  // Parse stored curriculum track IDs.
  // Unknown or missing IDs safely default to experimental.
  static AcademicTrack fromId(String id) {
    switch (id.trim().toLowerCase()) {
      case 'experimental':
      case 'exp':
        return AcademicTrack.experimental;

      case 'math':
      case 'mathematics':
        return AcademicTrack.math;

      case 'humanities':
      case 'humanity':
        return AcademicTrack.humanities;

      default:
        return AcademicTrack.experimental;
    }
  }
}

/// One subject within a specific grade + track.
class CurriculumSubject {
  const CurriculumSubject({
    required this.id,
    required this.title,
    required this.grade,
    required this.track,
    required this.textbookTitle,
    this.edition,
    this.sourceUrl,
    this.verified = false,
    this.coverImageUrl,
    this.visualStyle = 'auto',
    this.openingEffect = 'fade',
    this.symbolEffect = 'none',
    this.archived = false,
    this.chapters = const [],
  });

  final String id;
  final String title;
  final AcademicGrade grade;
  final AcademicTrack track;
  final String textbookTitle;

  /// Academic year / edition of the textbook, e.g. "1403".
  final String? edition;

  /// Official source reference.
  final String? sourceUrl;

  /// True only when textbook information has been officially verified.
  final bool verified;
  final String? coverImageUrl;
  /// Manager-selected book cover/presentation preset.
  final String visualStyle;
  /// Student-facing book opening animation preset.
  final String openingEffect;
  /// Explicit manager-selected animated subject symbol preset.
  final String symbolEffect;
  final bool archived;

  final List<CurriculumChapter> chapters;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'grade': grade.id,
        'track': track.id,
        'textbookTitle': textbookTitle,
        'edition': edition,
        'sourceUrl': sourceUrl,
        'verified': verified,
        'coverImageUrl': coverImageUrl,
        'visualStyle': visualStyle,
        'openingEffect': openingEffect,
        'symbolEffect': symbolEffect,
        'archived': archived,
        'chapters': chapters.map((c) => c.toJson()).toList(),
      };

  factory CurriculumSubject.fromJson(Map<String, dynamic> json) {
    return CurriculumSubject(
      id: json['id'] as String,
      title: json['title'] as String,
      grade: AcademicGradeX.fromId(
        json['grade'] as String? ?? 'grade_10',
      ),
      track: AcademicTrackX.fromId(
        json['track'] as String? ?? 'experimental',
      ),
      textbookTitle: json['textbookTitle'] as String,
      edition: json['edition'] as String?,
      sourceUrl: json['sourceUrl'] as String?,
      verified: json['verified'] as bool? ?? false,
      coverImageUrl: json['coverImageUrl'] as String?,
      visualStyle: json['visualStyle'] as String? ?? 'auto',
      openingEffect: json['openingEffect'] as String? ?? 'fade',
      symbolEffect: json['symbolEffect'] as String? ?? 'none',
      archived: json['archived'] as bool? ?? false,
      chapters: (json['chapters'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (chapter) => CurriculumChapter.fromJson(
              Map<String, dynamic>.from(chapter),
            ),
          )
          .toList(),
    );
  }

  CurriculumSubject copyWith({
    String? title,
    AcademicGrade? grade,
    AcademicTrack? track,
    String? textbookTitle,
    String? coverImageUrl,
    String? visualStyle,
    String? openingEffect,
    String? symbolEffect,
    bool? archived,
    String? edition,
    String? sourceUrl,
    bool? verified,
    List<CurriculumChapter>? chapters,
  }) =>
      CurriculumSubject(
        id: id,
        title: title ?? this.title,
        grade: grade ?? this.grade,
        track: track ?? this.track,
        textbookTitle: textbookTitle ?? this.textbookTitle,
        coverImageUrl: coverImageUrl ?? this.coverImageUrl,
        visualStyle: visualStyle ?? this.visualStyle,
        openingEffect: openingEffect ?? this.openingEffect,
        symbolEffect: symbolEffect ?? this.symbolEffect,
        archived: archived ?? this.archived,
        edition: edition ?? this.edition,
        sourceUrl: sourceUrl ?? this.sourceUrl,
        verified: verified ?? this.verified,
        chapters: chapters ?? this.chapters,
      );
}

/// A chapter belonging to a curriculum subject.
class CurriculumChapter {
  const CurriculumChapter({
    required this.number,
    required this.title,
    this.verified = false,
    this.lessons = const [],
  });

  final int number;
  final String title;
  final bool verified;
  final List<CurriculumLesson> lessons;

  Map<String, dynamic> toJson() => {
        'number': number,
        'title': title,
        'verified': verified,
        'lessons': lessons.map((lesson) => lesson.toJson()).toList(),
      };

  factory CurriculumChapter.fromJson(Map<String, dynamic> json) {
    return CurriculumChapter(
      number: json['number'] as int,
      title: json['title'] as String,
      verified: json['verified'] as bool? ?? false,
      lessons: (json['lessons'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (lesson) => CurriculumLesson.fromJson(
              Map<String, dynamic>.from(lesson),
            ),
          )
          .toList(),
    );
  }
}

/// A lesson belonging to a curriculum chapter.
class CurriculumLesson {
  const CurriculumLesson({
    required this.title,
    this.summary,
    this.verified = false,
  });

  final String title;
  final String? summary;
  final bool verified;

  Map<String, dynamic> toJson() => {
        'title': title,
        'summary': summary,
        'verified': verified,
      };

  factory CurriculumLesson.fromJson(Map<String, dynamic> json) {
    return CurriculumLesson(
      title: json['title'] as String,
      summary: json['summary'] as String?,
      verified: json['verified'] as bool? ?? false,
    );
  }
}
