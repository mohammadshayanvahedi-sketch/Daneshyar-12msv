// Unit tests for the VIP 12 offline search engine and Persian normalization.
import 'package:flutter_test/flutter_test.dart';
import 'package:daneshyar/services/persian_text.dart';
import 'package:daneshyar/services/search_engine.dart';

void main() {
  group('PersianText.normalize', () {
    test('normalizes Arabic yeh to Persian yeh', () {
      expect(PersianText.normalize('ميتوز'), 'میتوز');
    });

    test('normalizes Arabic kaf to Persian kaf', () {
      expect(PersianText.normalize('كيهان'), 'کیهان');
    });

    test('normalizes Arabic-Indic digits', () {
      expect(PersianText.normalize('۱۲۳'), '123');
      expect(PersianText.normalize('١٢٣'), '123');
    });

    test('strips diacritics', () {
      expect(PersianText.normalize('مُ'), 'م');
    });

    test('strips tatweel and ZWNJ', () {
      expect(PersianText.normalize('آرایه‌های'), 'آرایه های');
    });

    test('tokenizes into lowercase terms', () {
      expect(PersianText.tokenize('قانون دوم نیوتون'), ['قانون', 'دوم', 'نیوتون']);
    });
  });

  group('SearchEngine', () {
    test('finds chemistry content when searching یون', () {
      final engine = SearchEngine();
      engine.addDocument(const SearchDocument(
        id: 'chem1',
        type: 'chapter',
        title: 'شیمی • یون‌ها',
        body: 'یون یک اتم یا مولکول باردار است. یون‌های مثبت کاتیون و منفی آنیون نام دارند.',
        subjectId: 'chemistry',
        grade: 10,
        track: 'experimental',
        chapterNumber: 2,
      ));
      engine.addDocument(const SearchDocument(
        id: 'bio1',
        type: 'chapter',
        title: 'زیست‌شناسی',
        body: 'سلول واحد سازنده موجودات زنده است.',
        subjectId: 'biology',
      ));

      final results = engine.search('یون');
      expect(results, isNotEmpty);
      expect(results.first.document.id, 'chem1');
    });

    test('finds biology content when searching میتوز', () {
      final engine = SearchEngine();
      engine.addDocument(const SearchDocument(
        id: 'bio1',
        type: 'chapter',
        title: 'زیست‌شناسی • تقسیم سلولی',
        body: 'میتوز نوعی تقسیم سلولی است که در آن سلول مادر به دو سلول دختر تقسیم می‌شود.',
        subjectId: 'biology',
      ));
      engine.addDocument(const SearchDocument(
        id: 'math1',
        type: 'chapter',
        title: 'ریاضی',
        body: 'مشتق نرخ تغییر تابع است.',
        subjectId: 'math',
      ));

      final results = engine.search('میتوز');
      expect(results, isNotEmpty);
      expect(results.first.document.id, 'bio1');
    });

    test('exact phrase match outranks loose match', () {
      final engine = SearchEngine();
      engine.addDocument(const SearchDocument(
        id: 'a',
        type: 'lesson',
        title: 'قانون دوم نیوتون',
        body: 'قانون دوم نیوتون رابطه نیرو و شتاب را بیان می‌کند.',
        subjectId: 'physics',
      ));
      engine.addDocument(const SearchDocument(
        id: 'b',
        type: 'lesson',
        title: 'نیوتون',
        body: 'قانون اول نیوتون با قانون دوم تفاوت دارد.',
        subjectId: 'physics',
      ));

      final results = engine.search('قانون دوم نیوتون');
      expect(results, isNotEmpty);
      expect(results.first.document.id, 'a');
    });

    test('metadata filtering restricts results', () {
      final engine = SearchEngine();
      engine.addDocument(const SearchDocument(
        id: 'chem10',
        type: 'chapter',
        title: 'شیمی دهم',
        body: 'شیمی پایه دهم',
        subjectId: 'chemistry',
        grade: 10,
      ));
      engine.addDocument(const SearchDocument(
        id: 'chem11',
        type: 'chapter',
        title: 'شیمی یازدهم',
        body: 'شیمی پایه یازدهم',
        subjectId: 'chemistry',
        grade: 11,
      ));

      final results = engine.search('شیمی', grade: 11);
      expect(results.length, 1);
      expect(results.first.document.id, 'chem11');
    });

    test('returns empty when no match', () {
      final engine = SearchEngine();
      engine.addDocument(const SearchDocument(
        id: 'a',
        type: 'lesson',
        title: 'ریاضی',
        body: 'مشتق',
      ));
      expect(engine.search('زیست'), isEmpty);
    });
  });
}
