// ===== Subject (درس) model =====
// Represents one of the seven subjects: biology, chemistry, physics, math,
// persian, arabic, english.
import 'package:flutter/material.dart';

enum SubjectId {
  biology,
  chemistry,
  physics,
  math,
  persian,
  arabic,
  english,
}

extension SubjectIdData on SubjectId {
  String get id => name;

  String get title {
    switch (this) {
      case SubjectId.biology:
        return 'زیست‌شناسی';
      case SubjectId.chemistry:
        return 'شیمی';
      case SubjectId.physics:
        return 'فیزیک';
      case SubjectId.math:
        return 'ریاضی';
      case SubjectId.persian:
        return 'فارسی';
      case SubjectId.arabic:
        return 'عربی';
      case SubjectId.english:
        return 'زبان انگلیسی';
    }
  }

  String get chapterIntro {
    switch (this) {
      case SubjectId.biology:
        return 'فصل ۱ • دنیای زنده';
      case SubjectId.chemistry:
        return 'فصل ۱ • کیهان، زادگاه الفبای هستی';
      case SubjectId.physics:
        return 'فصل ۱ • فیزیک و اندازه‌گیری';
      case SubjectId.math:
        return 'فصل ۱ • مجموعه، الگو و دنباله';
      case SubjectId.persian:
        return 'درس ۱ • چشمه و سنگ';
      case SubjectId.arabic:
        return 'درس ۱ • مُراجَعَةُ المَکتَبَة';
      case SubjectId.english:
        return 'Lesson 1 • Greetings & Introductions';
    }
  }

  IconData get icon {
    switch (this) {
      case SubjectId.biology:
        return Icons.biotech_rounded;
      case SubjectId.chemistry:
        return Icons.science_rounded;
      case SubjectId.physics:
        return Icons.bolt_rounded;
      case SubjectId.math:
        return Icons.functions_rounded;
      case SubjectId.persian:
        return Icons.menu_book_rounded;
      case SubjectId.arabic:
        return Icons.translate_rounded;
      case SubjectId.english:
        return Icons.language_rounded;
    }
  }
}

class Subject {
  const Subject({
    required this.id,
    required this.title,
    required this.chapterIntro,
    required this.icon,
    required this.color,
    required this.chapters,
  });

  factory Subject.fromEnum(SubjectId sid, Color color, List<Chapter> chapters) {
    return Subject(
      id: sid.id,
      title: sid.title,
      chapterIntro: sid.chapterIntro,
      icon: sid.icon,
      color: color,
      chapters: chapters,
    );
  }

  final String id;
  final String title;
  final String chapterIntro;
  final IconData icon;
  final Color color;
  final List<Chapter> chapters;
}

class Chapter {
  const Chapter({
    required this.number,
    required this.title,
    this.summary = 'برای مشاهده متن درس وارد شوید.',
  });

  final int number;
  final String title;
  final String summary;
}
