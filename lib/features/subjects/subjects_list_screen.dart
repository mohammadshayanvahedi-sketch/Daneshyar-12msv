// ===== Student-scoped curriculum list =====
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/widgets/glass_card.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../app/providers.dart';
import '../../data/models/curriculum.dart';

class SubjectsListScreen extends ConsumerWidget {
  const SubjectsListScreen({super.key});

  AcademicGrade? _grade(Object? value) {
    if (value is int) {
      for (final item in AcademicGrade.values) {
        if (item.number == value) return item;
      }
    }
    if (value is String && value.trim().isNotEmpty) {
      return AcademicGradeX.fromId(value);
    }
    return null;
  }

  AcademicTrack? _track(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return AcademicTrackX.fromId(value);
    }
    return null;
  }

  Color _accent(CurriculumSubject subject) {
    switch (subject.visualStyle) {
      case 'biology': return AppColors.biology;
      case 'chemistry': return AppColors.chemistry;
      case 'physics': return AppColors.physics;
      case 'math': return AppColors.math;
      case 'humanities':
      case 'literature': return AppColors.persian;
      case 'classic': return AppColors.blue;
      default:
        return switch (subject.track) {
          AcademicTrack.experimental => AppColors.biology,
          AcademicTrack.math => AppColors.math,
          AcademicTrack.humanities => AppColors.persian,
        };
    }
  }

  Widget _cover(CurriculumSubject subject, Color color) {
    final path = subject.coverImageUrl;
    if (path == null || path.isEmpty) {
      return Icon(subject.track.icon, color: color, size: 28);
    }
    if (path.startsWith('http')) {
      return Image.network(path, width: 54, height: 68, fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Icon(subject.track.icon, color: color));
    }
    final file = File(path);
    return file.existsSync()
        ? Image.file(file, width: 54, height: 68, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Icon(subject.track.icon, color: color))
        : Icon(subject.track.icon, color: color, size: 28);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(activeStudentProfileProvider);
    final profile = profileAsync.valueOrNull;
    final grade = _grade(profile?['grade']);
    final track = _track(profile?['track']);
    final role = ref.watch(roleProvider);
    final allSubjects = ref.watch(curriculumProvider);
    final subjects = grade == null || track == null
        ? <CurriculumSubject>[]
        : allSubjects.where((s) =>
            s.grade == grade && s.track == track && !s.archived).toList();
    final manager = role == 'school_manager' ||
        role == 'organization_manager' || role == 'admin';
    final teacher = role == 'teacher';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('درس‌های من'),
        automaticallyImplyLeading: true,
        actions: [
          if (manager || teacher)
            IconButton(
              tooltip: 'مدیریت درس‌ها و کتاب‌ها',
              onPressed: () => context.push(
                manager ? '/admin/curriculum' : '/teacher/curriculum',
              ),
              icon: const Icon(Icons.tune_rounded),
            ),
        ],
      ),
      body: profileAsync.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
              children: [
                GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    const Icon(Icons.school_outlined, color: AppColors.blue),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        grade == null || track == null
                            ? 'پایه و رشته در پروفایل دانش‌آموز ثبت نشده است.'
                            : 'پایه ${grade.title} • ${track.title}',
                        style: AppTextStyles.body,
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
                if (grade == null || track == null)
                  const GlassCard(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'برای نمایش درس‌های متناسب، ابتدا پایه و رشته تحصیلی را در پروفایل ثبت کنید.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMuted,
                    ),
                  )
                else if (subjects.isEmpty)
                  const GlassCard(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(Icons.menu_book_rounded, size: 34, color: AppColors.purple),
                        SizedBox(height: 10),
                        Text(
                          'هنوز درسی برای این پایه و رشته ثبت نشده است.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.body,
                        ),
                        SizedBox(height: 6),
                        Text(
                          'محتوای آموزشی توسط دبیر مربوطه اضافه می‌شود.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMuted,
                        ),
                      ],
                    ),
                  )
                else
                  ...subjects.map((subject) {
                    final color = _accent(subject);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GlassCard(
                        onTap: () => context.push(
                          '/curriculum/subject?id=${Uri.encodeComponent(subject.id)}',
                        ),
                        padding: const EdgeInsets.all(14),
                        borderColor: color.withOpacity(.28),
                        child: Row(children: [
                          Container(
                            width: 54,
                            height: 68,
                            alignment: Alignment.center,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: color.withOpacity(.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: _cover(subject, color),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(subject.title,
                                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 4),
                                Text(subject.textbookTitle, style: AppTextStyles.caption),
                                const SizedBox(height: 8),
                                Text(
                                  subject.chapters.isEmpty
                                      ? 'محتوای آموزشی توسط دبیر مربوطه اضافه می‌شود'
                                      : '${subject.chapters.length} فصل • ${subject.chapters.fold<int>(0, (sum, chapter) => sum + chapter.lessons.length)} درس',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted),
                        ]),
                      ),
                    );
                  }),
              ],
            ),
    );
  }
}
