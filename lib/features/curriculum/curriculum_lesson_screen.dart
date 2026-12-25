// ===== Lesson reader (VIP 12) =====
// Displays a lesson's title, summary and source reference. If the lesson has
// no authored text yet, it clearly says so instead of inventing content.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/dana_guide.dart';
import '../../data/models/curriculum.dart';
import '../../core/widgets/academic_backdrop.dart';
import '../../data/models/learning_content.dart';
import '../teacher/teacher_scope.dart';

class CurriculumLessonScreen extends ConsumerWidget {
  const CurriculumLessonScreen({
    super.key,
    required this.subjectId,
    required this.chapterNumber,
    required this.lessonTitle,
  });

  final String subjectId;
  final int chapterNumber;
  final String lessonTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(curriculumProvider);
    final subjectMatches = subjects.where((s) => s.id == subjectId);
    final subject = subjectMatches.isEmpty ? null : subjectMatches.first;
    final role = ref.watch(roleProvider);
    String? studentClassId;
    if (role == 'student') {
      final scope = ref.watch(activeStudentProfileProvider);
      if (scope.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final profile = scope.valueOrNull;
      studentClassId = normalizeClassroomScope(profile?['classroom']?.toString());
      if (subject == null ||
          !studentMatchesCurriculumScope(profile, subject)) {
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: const Text('دسترسی به درس')),
          body: const Center(child: Text('این درس برای پایه و رشته حساب شما در دسترس نیست.')),
        );
      }
    }
    final chapterMatches =
        subject == null ? const <CurriculumChapter>[] : subject.chapters.where((c) => c.number == chapterNumber);
    final chapter = chapterMatches.isEmpty ? null : chapterMatches.first;
    final lessonMatches =
        chapter == null ? const <CurriculumLesson>[] : chapter.lessons.where((l) => l.title == lessonTitle);
    final lesson = lessonMatches.isEmpty ? null : lessonMatches.first;
    final allLearningContent = ref.watch(learningContentProvider);
    final contentLoaded = ref.watch(learningContentLoadedProvider);
    final accent = _bookAccent(subject);
    final lessonResources = allLearningContent.where((item) {
      if (item.subjectId != subjectId ||
          item.chapterNumber != chapterNumber ||
          (item.lessonTitle != null && item.lessonTitle != lessonTitle)) {
        return false;
      }
      if (role == 'student' &&
          !item.allClassesInGradeTrack &&
          (studentClassId == null ||
              studentClassId.isEmpty ||
              normalizeClassroomScope(item.classId) != studentClassId)) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(lesson?.title ?? 'درس')),
      body: Stack(children: [Positioned.fill(child: AcademicBackdrop(grade: subject?.grade ?? AcademicGrade.grade10, track: subject?.track ?? AcademicTrack.experimental)), ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          const DanaGuide(role: 'student', message: 'برای دیدن جزوه‌ها و عکس صفحه کتاب، دکمه‌های پایین توضیحات را لمس کن؛ تصویرها قابلیت بزرگ‌نمایی دارند.'),
          GlassCard(
            borderColor: accent.withOpacity(0.34),
            gradient: LinearGradient(
              colors: [accent.withOpacity(0.12), AppColors.panel],
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lesson?.title ?? lessonTitle, style: AppTextStyles.h1),
                const SizedBox(height: 8),
                Text(
                  '${subject?.title ?? ''} • ${subject?.textbookTitle ?? ''} • '
                  'فصل $chapterNumber ${chapter?.title ?? ''}',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 12),
                if (lesson?.summary != null && lesson!.summary!.isNotEmpty)
                  Text(lesson!.summary!, style: AppTextStyles.body),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: Text('محتوای ثبت‌شده برای همین درس', style: AppTextStyles.h2)),
                    Text('${lessonResources.length}', style: AppTextStyles.caption),
                  ],
                ),
                const SizedBox(height: 8),
                if (!contentLoaded)
                  const Center(child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ))
                else if (lessonResources.isEmpty)
                  GlassCard(
                    padding: const EdgeInsets.all(14),
                    gradient: LinearGradient(
                      colors: [accent.withOpacity(.12), AppColors.panel],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderColor: accent.withOpacity(.28),
                    child: Row(children: [
                      Container(
                        width: 42, height: 42,
                        decoration: BoxDecoration(
                          color: accent.withOpacity(.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.auto_stories_rounded, color: accent),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(
                        role == 'student' && (studentClassId == null || studentClassId.isEmpty)
                            ? 'برای نمایش محتوای کلاس، ابتدا کلاس خود را در پرونده دانش‌آموز تکمیل کنید.'
                            : 'محتوای آموزشی این بخش توسط دبیر مربوطه اضافه می‌شود.',
                        style: AppTextStyles.bodyMuted,
                      )),
                    ]),
                  )
                else
                  ...lessonResources.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GlassCard(
                      borderColor: accent.withOpacity(0.22),
                      onTap: () => context.push(
                        '/content/${item.id}?subjectId=${Uri.encodeComponent(subjectId)}&type=lesson',
                      ),
                      padding: const EdgeInsets.all(13),
                      child: Row(children: [
                        Icon(
                          item.attachmentPath != null
                              ? Icons.picture_as_pdf_rounded
                              : item.pageImagePath != null
                                  ? Icons.image_outlined
                                  : Icons.article_outlined,
                          color: AppColors.purple,
                          size: 25,
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                            Text(
                              '${item.type.learningContentLabel} • ${item.pageNumber == null ? 'بدون شماره صفحه' : 'صفحه ${item.pageNumber}'} • ${item.attachmentPath != null ? 'PDF' : item.pageImagePath != null ? 'تصویر' : 'متن'}',
                              style: AppTextStyles.caption,
                            ),
                          ],
                        )),
                        const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted),
                      ]),
                    ),
                  )),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => context.push('/content?subjectId=${Uri.encodeComponent(subjectId)}&type=note&chapter=$chapterNumber'),
                  icon: const Icon(Icons.menu_book_rounded),
                  label: const Text('جزوه‌ها و تصاویر این فصل'),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.push('/content?subjectId=${Uri.encodeComponent(subjectId)}&type=question&chapter=$chapterNumber'),
                  icon: const Icon(Icons.quiz_outlined),
                  label: const Text('نمونه سؤال‌های این فصل'),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.bgAlt,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.stroke),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        lesson?.verified == true ? Icons.verified_rounded : Icons.info_outline_rounded,
                        color: lesson?.verified == true ? AppColors.success : AppColors.warning,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          lesson?.verified == true
                              ? 'این بخش با منبع رسمی تأیید شده است.'
                              : 'این بخش هنوز با منبع رسمی تأیید نشده است.',
                          style: AppTextStyles.caption,
                        ),
                      ),
                    ],
                  ),
                ),
                if (subject?.sourceUrl != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    'منبع رسمی: ${subject!.sourceUrl}',
                    style: AppTextStyles.caption,
                  ),
                ],
              ],
            ),
          ),
        ],
      )]),
    );
  }
  Color _bookAccent(CurriculumSubject? subject) {
    if (subject == null) return AppColors.purple;
    switch (subject.visualStyle) {
      case 'biology': return AppColors.biology;
      case 'chemistry': return AppColors.chemistry;
      case 'physics': return AppColors.physics;
      case 'math': return AppColors.math;
      case 'humanities':
      case 'literature': return AppColors.persian;
      case 'classic': return AppColors.blue;
      default:
        if (subject.grade == AcademicGrade.grade10) {
          return switch (subject.track) {
            AcademicTrack.experimental => AppColors.biology,
            AcademicTrack.math => AppColors.math,
            AcademicTrack.humanities => AppColors.persian,
          };
        }
        if (subject.grade == AcademicGrade.grade11) {
          return switch (subject.track) {
            AcademicTrack.experimental => AppColors.chemistry,
            AcademicTrack.math => AppColors.physics,
            AcademicTrack.humanities => AppColors.purple,
          };
        }
        return switch (subject.track) {
          AcademicTrack.experimental => AppColors.glowYellow,
          AcademicTrack.math => AppColors.blue,
          AcademicTrack.humanities => AppColors.persian,
        };
    }
  }

}
