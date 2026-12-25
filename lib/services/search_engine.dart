// ===== Offline full-text search engine (VIP 12) =====
// A lightweight, on-device inverted index with Persian-aware normalization.
// It searches actual document contents (not just filenames), supports keyword,
// exact-phrase and concept search, metadata filtering (subject/grade/track/
// chapter) and relevance ranking. No network is required.

import 'dart:math' as math;

import 'persian_text.dart';

class SearchDocument {
  const SearchDocument({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.subjectId,
    this.grade,
    this.track,
    this.chapterNumber,
    this.sourceRef,
  });

  final String id;

  /// subject | chapter | lesson | note | content | doc | video
  final String type;
  final String title;
  final String body;
  final String? subjectId;
  final int? grade;
  final String? track;
  final int? chapterNumber;
  final String? sourceRef;

  /// A compact preview of the body.
  String get preview {
    final t = body.trim();
    return t.length > 200 ? t.substring(0, 200) : t;
  }
}

class SearchResult {
  const SearchResult({
    required this.document,
    required this.score,
    required this.matchedTerms,
    this.snippet,
  });

  final SearchDocument document;
  final double score;
  final List<String> matchedTerms;
  final String? snippet;
}

class _Posting {
  _Posting(this.docIndex, this.positions);
  final int docIndex;
  final List<int> positions;
}

class SearchEngine {
  final List<SearchDocument> _documents = [];
  final Map<String, List<_Posting>> _inverted = {};
  int _revision = 0;

  int get documentCount => _documents.length;
  int get revision => _revision;

  List<SearchDocument> get documents => List.unmodifiable(_documents);

  void clear() {
    _documents.clear();
    _inverted.clear();
    _revision++;
  }

  void addDocument(SearchDocument document) {
    final docIndex = _documents.length;
    _documents.add(document);

    final titleTerms = PersianText.tokenize(document.title);
    final bodyTerms = PersianText.tokenize(document.body);

    final positions = <String, List<int>>{};
    var pos = 0;
    for (final term in titleTerms) {
      positions.putIfAbsent(term, () => []).add(pos++);
    }
    for (final term in bodyTerms) {
      positions.putIfAbsent(term, () => []).add(pos++);
    }

    positions.forEach((term, posList) {
      _inverted.putIfAbsent(term, () => []).add(_Posting(docIndex, posList));
    });

    _revision++;
  }

  void addDocuments(Iterable<SearchDocument> documents) {
    for (final d in documents) {
      addDocument(d);
    }
  }

  double _idf(String term) {
    final n = _documents.length;
    if (n == 0) return 0;
    final df = _inverted[term]?.length ?? 0;
    if (df == 0) return 0;
    return 1.0 + (math.log(n / df) / math.ln2);
  }

  /// Searches the index. Returns results sorted by relevance (descending).
  List<SearchResult> search(
    String query, {
    String? subjectId,
    int? grade,
    String? track,
    int? chapterNumber,
    int limit = 40,
  }) {
    if (query.trim().isEmpty) return const [];

    final terms = PersianText.tokenize(query);
    if (terms.isEmpty) return const [];

    final scores = <int, double>{};
    final matched = <int, Set<String>>{};
    final phraseTerms = <String>[];

    // Track exact phrase positions (consecutive terms).
    final termPostings = <String, List<_Posting>>{};
    for (final term in terms) {
      final p = _inverted[term];
      if (p == null) continue;
      termPostings[term] = p;
      phraseTerms.add(term);
    }

    if (termPostings.isEmpty) return const [];

    for (final entry in termPostings.entries) {
      final term = entry.key;
      final idf = _idf(term);
      for (final posting in entry.value) {
        final doc = _documents[posting.docIndex];

        // Metadata filtering.
        if (subjectId != null && doc.subjectId != subjectId) continue;
        if (grade != null && doc.grade != grade) continue;
        if (track != null && doc.track != track) continue;
        if (chapterNumber != null && doc.chapterNumber != chapterNumber) {
          continue;
        }

        final tf = posting.positions.length;
        var score = (1.0 + (math.log(tf.toDouble()) / math.ln2)) * idf;

        // Title matches weigh more.
        final titleTerms = PersianText.tokenize(doc.title);
        if (titleTerms.contains(term)) {
          score += 3.0 * idf;
        }
        if (doc.type == 'subject') score += 2.0;
        if (doc.type == 'chapter') score += 1.0;

        scores[posting.docIndex] = (scores[posting.docIndex] ?? 0) + score;
        matched.putIfAbsent(posting.docIndex, () => {}).add(term);
      }
    }

    // Exact phrase bonus: docs where all query terms appear in order.
    if (phraseTerms.length > 1) {
      final candidateDocs = <int>{};
      final first = termPostings[phraseTerms.first]!;
      for (final p in first) {
        candidateDocs.add(p.docIndex);
      }
      for (final docIndex in candidateDocs) {
        if (_hasPhrase(docIndex, phraseTerms)) {
          scores[docIndex] = (scores[docIndex] ?? 0) + 6.0;
        }
      }
    }

    final results = <SearchResult>[];
    scores.forEach((docIndex, score) {
      final doc = _documents[docIndex];
      results.add(SearchResult(
        document: doc,
        score: score,
        matchedTerms: matched[docIndex]?.toList() ?? const [],
        snippet: _buildSnippet(doc, terms),
      ));
    });

    results.sort((a, b) => b.score.compareTo(a.score));
    return results.take(limit).toList();
  }

  bool _hasPhrase(int docIndex, List<String> terms) {
    final first = _inverted[terms.first];
    if (first == null) return false;
    for (final posting in first) {
      if (posting.docIndex != docIndex) continue;
      for (final start in posting.positions) {
        var ok = true;
        var expected = start + 1;
        for (var i = 1; i < terms.length; i++) {
          final next = _inverted[terms[i]];
          if (next == null) {
            ok = false;
            break;
          }
          var found = false;
          for (final p in next) {
            if (p.docIndex == docIndex && p.positions.contains(expected)) {
              found = true;
              break;
            }
          }
          if (!found) {
            ok = false;
            break;
          }
          expected++;
        }
        if (ok) return true;
      }
    }
    return false;
  }

  String? _buildSnippet(SearchDocument doc, List<String> terms) {
    final normalizedBody = PersianText.normalize(doc.body);
    if (normalizedBody.isEmpty) return null;

    final lowerBody = normalizedBody.toLowerCase();
    var bestIndex = -1;
    var bestTerm = '';
    for (final term in terms) {
      final idx = lowerBody.indexOf(term);
      if (idx >= 0 && (bestIndex == -1 || idx < bestIndex)) {
        bestIndex = idx;
        bestTerm = term;
      }
    }
    if (bestIndex < 0) return null;

    final start = (bestIndex - 60).clamp(0, lowerBody.length);
    final end = (bestIndex + bestTerm.length + 120).clamp(0, lowerBody.length);
    final snippet = normalizedBody.substring(start, end);
    return (start > 0 ? '… ' : '') + snippet + (end < normalizedBody.length ? ' …' : '');
  }
}
