
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/dana_guide.dart';
import '../../data/models/learning_content.dart';
import '../teacher/teacher_scope.dart';

class ContentReaderScreen extends ConsumerWidget {
  const ContentReaderScreen({
    super.key,
    required this.subjectId,
    required this.type,
    this.chapterNumber,
    this.contentId,
  });

  final String subjectId;
  final String type;
  final int? chapterNumber;
  final String? contentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allContents = ref.watch(learningContentProvider);
    final isLoaded = ref.watch(learningContentLoadedProvider);
    final allSubjects = ref.watch(curriculumProvider);
    final subjectMatches = allSubjects.where((s) => s.id == subjectId).toList();
    final subject = subjectMatches.isEmpty ? null : subjectMatches.first;

    final selected = contentId == null
        ? null
        : _findContent(allContents, contentId!);

    final role = ref.watch(roleProvider);
    String? studentClassId;
    if (role == 'student') {
      final scope = ref.watch(activeStudentProfileProvider);
      if (scope.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final profile = scope.valueOrNull;
      studentClassId = (profile?['classroom'] ?? '').toString().trim();
      final targetId = selected?.subjectId ?? subjectId;
      final targetMatches = allSubjects.where((s) => s.id == targetId);
      final targetSubject = targetMatches.isEmpty ? null : targetMatches.first;
      if (targetSubject == null ||
          (selected != null && selected.subjectId != subjectId) ||
          (selected != null && !selected.allClassesInGradeTrack &&
              (studentClassId!.isEmpty || normalizeClassroomScope(selected.classId) != normalizeClassroomScope(studentClassId))) ||
          !studentMatchesCurriculumScope(profile, targetSubject)) {
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: const Text('دسترسی به محتوا')),
          body: const Center(child: Text('این محتوا برای پایه و رشته حساب شما در دسترس نیست.')),
        );
      }
    }

    if (contentId != null) {
      if (!isLoaded) {
        return const Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(child: CircularProgressIndicator()),
        );
      }
      return _detail(context, ref, selected);
    }

    final items = allContents.where((item) {
      if (item.subjectId != subjectId || item.type != type) {
        return false;
      }
      if (role == 'student' &&
          !item.allClassesInGradeTrack &&
          (studentClassId == null ||
              studentClassId!.isEmpty ||
              normalizeClassroomScope(item.classId) != normalizeClassroomScope(studentClassId))) {
        return false;
      }

      if (chapterNumber != null &&
          item.chapterNumber != chapterNumber) {
        return false;
      }

      return true;
    }).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    final heading = type.learningContentLabel;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('$heading — ${subject?.title ?? ''}'),
      ),
      body: !isLoaded
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : items.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const DanaGuide(
                          role: 'student',
                          message: 'این قفسه هنوز خالی است؛ به‌محض اینکه مدیر یا معلم برای همین درس و کلاس محتوا ثبت کند، اینجا می‌بینی.',
                        ),
                        const SizedBox(height: 12),
                        GlassCard(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0.82, end: 1),
                                duration: const Duration(milliseconds: 650),
                                curve: Curves.easeOutBack,
                                builder: (context, scale, child) =>
                                    Transform.scale(scale: scale, child: child),
                                child: Icon(
                                  type == 'question'
                                      ? Icons.quiz_rounded
                                      : Icons.auto_stories_rounded,
                                  color: AppColors.purple,
                                  size: 48,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'هنوز محتوایی برای «$heading» ثبت نشده',
                                style: AppTextStyles.h2,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'نگران نباش! هر جزوه، متن درس، تصویر صفحه یا نمونه‌سؤالی که برای کلاس شما ثبت شود، در همین بخش ظاهر می‌شود.',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.bodyMuted.copyWith(height: 1.8),
                              ),
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                decoration: BoxDecoration(
                                  color: AppColors.purple.withOpacity(0.10),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.purple.withOpacity(0.22)),
                                ),
                                child: const Text('قفسه آموزشی شما', style: AppTextStyles.caption),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final previewParts = <String>[
                      if (item.chapterNumber != null) 'فصل ${item.chapterNumber}',
                      if (item.lessonTitle != null) item.lessonTitle!,
                      if (item.pageNumber != null) 'صفحه ${item.pageNumber}',
                      if (item.type == 'question' && item.term != null) 'نوبت ${item.term}',
                      if (item.attachmentPath != null) 'فایل PDF',
                      if (item.pageImagePath != null) 'تصویر صفحه',
                      if (item.body.trim().isNotEmpty) item.body.replaceAll('\n', ' '),
                    ];

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassCard(
                        onTap: () => context.push(
                          '/content/${item.id}?subjectId=${Uri.encodeComponent(subjectId)}&type=${Uri.encodeComponent(type)}',
                        ),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.purple.withOpacity(0.14),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(
                                type == 'question'
                                    ? Icons.quiz_rounded
                                    : Icons.description_outlined,
                                color: AppColors.purple,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: AppTextStyles.body.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    previewParts.isEmpty ? heading : previewParts.join(' • '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_left_rounded,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  Widget _detail(BuildContext context, WidgetRef ref, LearningContent? item) {
    if (item == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('محتوا پیدا نشد'),
        ),
        body: const Center(
          child: Text('این محتوا در حافظه برنامه پیدا نشد.'),
        ),
      );
    }

    final subjectMatches = ref.watch(curriculumProvider).where((s) => s.id == item.subjectId).toList();
    final subject = subjectMatches.isEmpty ? null : subjectMatches.first;
    final color = AppColors.purple;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(item.title),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(18),
            borderColor: color.withOpacity(0.30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subject?.title ?? '',
                  style: AppTextStyles.caption.copyWith(
                    color: color,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.title,
                  style: AppTextStyles.h1,
                ),
                const SizedBox(height: 8),
                Text(
                  '${item.type.learningContentLabel}${item.chapterNumber == null ? '' : ' • فصل ${item.chapterNumber}'}${item.pageNumber == null ? '' : ' • صفحه ${item.pageNumber}'}${item.type == 'question' && item.term != null ? ' • نوبت ${item.term}' : ''}',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (item.pageImagePath != null && File(item.pageImagePath!).existsSync()) ...[
            GlassCard(
              padding: const EdgeInsets.all(10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('تصویر صفحه کتاب • برای بزرگ‌نمایی لمس کنید', style: AppTextStyles.caption),
                const SizedBox(height: 8),
                ClipRRect(borderRadius: BorderRadius.circular(10), child: InteractiveViewer(
                  minScale: 1, maxScale: 5, panEnabled: true, scaleEnabled: true,
                  child: Image.file(File(item.pageImagePath!), fit: BoxFit.contain, width: double.infinity),
                )),
              ]),
            ),
            const SizedBox(height: 12),
          ],
          if (item.attachmentPath != null &&
              File(item.attachmentPath!).existsSync()) ...[
            GlassCard(
              onTap: () => context.push(
                '/pdf-reader?path=${Uri.encodeComponent(item.attachmentPath!)}&title=${Uri.encodeComponent(item.attachmentName ?? item.title)}',
              ),
              padding: const EdgeInsets.all(15),
              child: Row(children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.danger.withOpacity(0.13),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.danger, size: 27),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('مطالعه فایل PDF در دانش‌یار', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                    Text(item.attachmentName ?? 'فایل آموزشی پیوست‌شده', style: AppTextStyles.caption),
                  ],
                )),
                const Icon(Icons.open_in_new_rounded, color: AppColors.blue),
              ]),
            ),
            const SizedBox(height: 12),
          ],
          if (item.body.trim().isNotEmpty)
            GlassCard(
              padding: const EdgeInsets.all(18),
              child: SelectableText(
                item.body,
                textDirection: TextDirection.rtl,
                style: AppTextStyles.body.copyWith(height: 1.9),
              ),
            ),
        ],
      ),
    );
  }
}

LearningContent? _findContent(
  List<LearningContent> items,
  String id,
) {
  for (final item in items) {
    if (item.id == id) {
      return item;
    }
  }

  return null;
}
