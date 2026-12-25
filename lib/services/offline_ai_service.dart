// ===== Offline AI educational assistant (VIP 12) =====
// A genuinely offline retrieval-based assistant. It indexes locally available
// content (the national curriculum catalog + user learning content) and
// answers by retrieving source-grounded passages. It never calls a network
// API and never invents an answer when no local content matches.

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/learning_content.dart';
import '../data/models/curriculum.dart';
import '../data/seed/curriculum_seed.dart';
import 'search_engine.dart';
import 'storage_service.dart';

class AiAnswer {
  const AiAnswer({
    required this.question,
    required this.hasSource,
    this.explanation,
    this.results = const [],
    this.limitation,
  });

  final String question;
  final bool hasSource;
  final String? explanation;
  final List<SearchResult> results;
  final String? limitation;
}

class OfflineAiService {
  OfflineAiService(this._storage);

  final StorageService _storage;
  SearchEngine? _engine;

  static const String _metaKey = 'daneshyar_v12_ai_index_meta';

  /// Builds (or rebuilds) the in-memory index from curriculum + learning
  /// content. Called lazily; runs off the UI thread via the caller.
  Future<SearchEngine> ensureIndexed() async {
    final existing = _engine;
    if (existing != null) return existing;

    final engine = SearchEngine();

    // 1. Curriculum documents.
    for (final subject in CurriculumSeed.all()) {
      engine.addDocument(SearchDocument(
        id: 'subject_${subject.id}',
        type: 'subject',
        title: subject.title,
        body:
            '${subject.title} • ${subject.textbookTitle} • ${subject.grade.title} '
            '${subject.track.title}',
        subjectId: subject.id,
        grade: subject.grade.number,
        track: subject.track.id,
        sourceRef: subject.sourceUrl,
      ));

      for (final chapter in subject.chapters) {
        engine.addDocument(SearchDocument(
          id: 'chapter_${subject.id}_${chapter.number}',
          type: 'chapter',
          title: 'فصل ${chapter.number} ${chapter.title}',
          body: '${subject.title} • ${subject.textbookTitle} • فصل ${chapter.number} '
              '${chapter.title} • پایه ${subject.grade.title} ${subject.track.title}',
          subjectId: subject.id,
          grade: subject.grade.number,
          track: subject.track.id,
          chapterNumber: chapter.number,
          sourceRef: subject.sourceUrl,
        ));

        for (final lesson in chapter.lessons) {
          engine.addDocument(SearchDocument(
            id: 'lesson_${subject.id}_${chapter.number}_${lesson.title}',
            type: 'lesson',
            title: lesson.title,
            body: '${lesson.title} • ${subject.title} • ${subject.textbookTitle} '
                '• فصل ${chapter.number} ${chapter.title} • پایه '
                '${subject.grade.title} ${subject.track.title}',
            subjectId: subject.id,
            grade: subject.grade.number,
            track: subject.track.id,
            chapterNumber: chapter.number,
            sourceRef: subject.sourceUrl,
          ));
        }
      }
    }

    // 2. User learning content (notes, lessons, questions).
    final contents = await _storage.getLearningContents();
    for (final content in contents) {
      engine.addDocument(SearchDocument(
        id: 'content_${content.id}',
        type: content.type,
        title: content.title,
        body: '${content.title} ${content.body}',
        subjectId: content.subjectId.isEmpty ? null : content.subjectId,
        chapterNumber: content.chapterNumber,
        sourceRef: 'محتوا محلی',
      ));
    }

    _engine = engine;
    await _persistMeta(engine);
    return engine;
  }

  Future<void> rebuild() async {
    _engine = null;
    await ensureIndexed();
  }

  Future<void> _persistMeta(SearchEngine engine) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _metaKey,
      jsonEncode({
        'documents': engine.documentCount,
        'revision': engine.revision,
        'indexedAt': DateTime.now().toIso8601String(),
      }),
    );
  }

  Future<Map<String, dynamic>> indexStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_metaKey);
    if (raw == null || raw.isEmpty) {
      return {'documents': 0, 'indexedAt': null};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return {'documents': 0, 'indexedAt': null};
  }

  /// Estimates storage used by the index (approximate, in bytes).
  Future<int> estimatedIndexBytes() async {
    final engine = await ensureIndexed();
    var bytes = 0;
    for (final d in engine.documents) {
      bytes += d.title.length * 2 + d.body.length * 2;
    }
    return bytes;
  }

  Future<List<SearchResult>> search(
    String query, {
    String? subjectId,
    int? grade,
    String? track,
    int? chapterNumber,
    int limit = 40,
  }) async {
    final engine = await ensureIndexed();
    return engine.search(
      query,
      subjectId: subjectId,
      grade: grade,
      track: track,
      chapterNumber: chapterNumber,
      limit: limit,
    );
  }

  /// Answers a student question using the local knowledge base.
  Future<AiAnswer> ask(String question) async {
    final results = await search(question, limit: 6);
    if (results.isEmpty) {
      return AiAnswer(
        question: question,
        hasSource: false,
        limitation: 'در دانش‌نامه محلی این دستگاه مطلب مرتبطی پیدا نشد. '
            'می‌توانید از بخش «مدیریت محتوا» جزوه یا متن آموزشی اضافه کنید '
            'یا عبارت دیگری را جستجو کنید.',
      );
    }

    final top = results.first;
    final source = top.document;

    final sb = StringBuffer();
    sb.writeln('پاسخ بر اساس منابع محلی این دستگاه:');
    sb.writeln();
    sb.writeln('منبع: ${source.title}');
    if (source.subjectId != null) {
      sb.writeln('درس: ${source.subjectId}');
    }
    if (source.grade != null) {
      sb.writeln('پایه: ${source.grade}');
    }
    if (source.track != null) {
      sb.writeln('رشته: ${source.track}');
    }
    if (source.chapterNumber != null) {
      sb.writeln('فصل: ${source.chapterNumber}');
    }
    if (source.sourceRef != null && source.sourceRef!.isNotEmpty) {
      sb.writeln('مرجع: ${source.sourceRef}');
    }
    sb.writeln();
    sb.writeln('بخش مرتبط:');
    sb.writeln(top.snippet ?? source.preview);

    return AiAnswer(
      question: question,
      hasSource: true,
      explanation: sb.toString(),
      results: results,
    );
  }
}
