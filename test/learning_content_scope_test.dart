import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daneshyar/services/storage_service.dart';
import 'package:daneshyar/data/models/learning_content.dart';
import 'package:daneshyar/features/teacher/teacher_scope.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('manager content is saved in the shared store read by student accounts', () async {
    final storage = StorageService();
    final item = LearningContent(
      id: 'student-visible-resource',
      subjectId: 'biology-10',
      type: 'lesson',
      title: 'ساختار یاخته',
      body: 'متن ثبت‌شده توسط مدیر',
      chapterNumber: 1,
      lessonTitle: 'ساختار یاخته',
      classId: '10 تجربی 1',
      updatedAt: DateTime(2026, 12, 24),
    );

    await storage.saveLearningContents([item]);
    final studentRead = await storage.getLearningContents();
    expect(studentRead, hasLength(1));
    expect(studentRead.single.id, item.id);
    expect(studentRead.single.lessonTitle, item.lessonTitle);
    expect(studentRead.single.classId, item.classId);
  });

  test('Persian and English classroom digits normalize consistently', () {
    expect(normalizeClassroomScope('۱۰ تجربی ۱'), '10 تجربی 1');
    expect(normalizeClassroomScope('10 تجربي 1'), '10 تجربی 1');
  });

  test('learning resource can target every class in the same grade and track', () {
    final item = LearningContent(
      id: 'all-grade-classes', subjectId: 'biology-10', type: 'note',
      title: 'جزوه مشترک', body: 'متن', chapterNumber: 1,
      allClassesInGradeTrack: true, updatedAt: DateTime(2026, 12, 26),
    );
    final restored = LearningContent.fromJson(item.toJson());
    expect(restored.allClassesInGradeTrack, isTrue);
    expect(restored.classId, isNull);
  });

  test('learning resource preserves exact classroom scope', () {
    final item = LearningContent(
      id: 'resource-1',
      subjectId: 'biology-10',
      type: 'note',
      title: 'جزوه فصل اول',
      body: 'متن',
      chapterNumber: 1,
      pageNumber: 27,
      classId: '10 تجربی 1',
      lessonTitle: 'ساختار یاخته',
      attachmentPath: '/app/docs/biology.pdf',
      attachmentName: 'biology.pdf',
      updatedAt: DateTime(2026, 12, 24),
    );

    final restored = LearningContent.fromJson(item.toJson());
    expect(restored.classId, '10 تجربی 1');
    expect(restored.allClassesInGradeTrack, isFalse);
    expect(restored.pageNumber, 27);
    expect(restored.lessonTitle, 'ساختار یاخته');
    expect(restored.attachmentPath, '/app/docs/biology.pdf');
    expect(restored.attachmentName, 'biology.pdf');
    expect(restored.copyWith(classId: '10 تجربی 2').classId, '10 تجربی 2');
    expect(restored.copyWith(clearClass: true).classId, isNull);
    expect(restored.copyWith(clearLesson: true).lessonTitle, isNull);
    expect(restored.copyWith(clearAttachment: true).attachmentPath, isNull);
  });
}
