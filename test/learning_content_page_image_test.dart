import 'package:flutter_test/flutter_test.dart';
import 'package:daneshyar/data/models/learning_content.dart';

void main() {
  group('LearningContent page image persistence', () {
    test('serializes and restores the attached textbook page image', () {
      final item = LearningContent(
        id: 'resource-1',
        subjectId: 'exp10_biology',
        type: 'note',
        title: 'تصویر صفحه اول',
        body: 'توضیحات تصویر',
        chapterNumber: 1,
        pageImagePath: '/app/docs/page-1.jpg',
        updatedAt: DateTime(2026, 12, 23),
      );

      final restored = LearningContent.fromJson(item.toJson());

      expect(restored.pageImagePath, '/app/docs/page-1.jpg');
      expect(restored.subjectId, 'exp10_biology');
      expect(restored.chapterNumber, 1);
      expect(restored.body, 'توضیحات تصویر');
    });

    test('persists first and second term metadata for sample-question resources', () {
      final item = LearningContent(
        id: 'sample-question-1',
        subjectId: 'exp10_biology',
        type: 'question',
        title: 'نمونه سؤال نوبت دوم',
        body: 'متن نمونه سؤال',
        chapterNumber: 2,
        attachmentPath: '/app/docs/sample-questions.pdf',
        attachmentName: 'sample-questions.pdf',
        term: 'دوم',
        updatedAt: DateTime(2026, 12, 24),
      );

      final restored = LearningContent.fromJson(item.toJson());

      expect(restored.type, 'question');
      expect(restored.term, 'دوم');
      expect(restored.attachmentPath, '/app/docs/sample-questions.pdf');
    });

    test('loads older saved content without a page image field', () {
      final restored = LearningContent.fromJson({
        'id': 'legacy-resource',
        'subjectId': 'exp10_biology',
        'type': 'note',
        'title': 'جزوه قدیمی',
        'body': 'متن قبلی',
        'chapterNumber': 2,
        'updatedAt': '2026-12-20T10:00:00.000',
      });

      expect(restored.pageImagePath, isNull);
      expect(restored.title, 'جزوه قدیمی');
    });
  });
}
