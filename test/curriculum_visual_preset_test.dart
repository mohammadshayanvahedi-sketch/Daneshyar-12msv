import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daneshyar/services/v12_storage_service.dart';
import 'package:daneshyar/data/models/curriculum.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('manager book changes persist as overrides instead of seed-only edits', () async {
    final storage = V12StorageService();
    final subject = CurriculumSubject(
      id: 'manager-added-book',
      title: 'زیست‌شناسی پیشرفته',
      grade: AcademicGrade.grade11,
      track: AcademicTrack.experimental,
      textbookTitle: 'کتاب زیست یازدهم',
      visualStyle: 'biology',
      openingEffect: 'slide',
      symbolEffect: 'biology',
      chapters: const [
        CurriculumChapter(number: 1, title: 'تنظیم عصبی'),
      ],
    );

    await storage.saveCurriculumOverride(subject);
    final restored = await storage.readCurriculumOverrides();
    expect(restored[subject.id]?.title, subject.title);
    expect(restored[subject.id]?.chapters.single.title, 'تنظیم عصبی');
    expect(restored[subject.id]?.openingEffect, 'slide');
    expect(restored[subject.id]?.symbolEffect, 'biology');
  });

  test('book presentation presets survive local serialization', () {
    final subject = CurriculumSubject(
      id: 'custom-10-exp-biology',
      title: 'زیست‌شناسی',
      grade: AcademicGrade.grade10,
      track: AcademicTrack.experimental,
      textbookTitle: 'زیست‌شناسی دهم',
      visualStyle: 'biology',
      openingEffect: 'glow',
      chapters: const [],
    );

    final restored = CurriculumSubject.fromJson(subject.toJson());
    expect(restored.visualStyle, 'biology');
    expect(restored.openingEffect, 'glow');
    expect(restored.symbolEffect, 'none');
    expect(restored.grade, AcademicGrade.grade10);
    expect(restored.track, AcademicTrack.experimental);
  });

  test('older curriculum records receive safe visual defaults', () {
    final subject = CurriculumSubject.fromJson({
      'id': 'legacy',
      'title': 'کتاب قدیمی',
      'grade': 'grade10',
      'track': 'experimental',
      'textbookTitle': 'کتاب',
      'verified': false,
      'archived': false,
      'chapters': [],
    });

    expect(subject.visualStyle, 'auto');
    expect(subject.openingEffect, 'fade');
    expect(subject.symbolEffect, 'none');
  });
}
