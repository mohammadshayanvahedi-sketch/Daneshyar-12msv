// ===== Curriculum browser (VIP 12) =====
// Selects one of the nine grade/track combinations and lists its verified
// subject catalog. Uses the existing Daneshyar design language.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/dana_guide.dart';
import '../../data/models/curriculum.dart';
import '../../core/widgets/academic_backdrop.dart';

class CurriculumBrowserScreen extends ConsumerStatefulWidget {
  const CurriculumBrowserScreen({super.key});
  @override
  ConsumerState<CurriculumBrowserScreen> createState() => _CurriculumBrowserScreenState();
}

class _CurriculumBrowserScreenState extends ConsumerState<CurriculumBrowserScreen> {
  AcademicGrade _grade = AcademicGrade.grade10;
  AcademicTrack _track = AcademicTrack.experimental;
  bool _scopeLoaded = false;
  bool _hasAssignedScope = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadStudentScope();
  }

  Future<void> _loadStudentScope() async {
    final storage = ref.read(storageProvider);
    final activeId = ref.read(activeStudentIdProvider) ??
        await storage.getActiveStudentId();
    final profiles = await storage.getStudentProfiles();
    Map<String, dynamic>? profile;
    for (final item in profiles) {
      if (item['id'] == activeId) {
        profile = item;
        break;
      }
    }

    var hasScope = false;
    if (profile != null) {
      final gradeValue = profile['grade'];
      final trackValue = profile['track']?.toString();
      final grade = AcademicGrade.values.where(
        (item) => item.number == gradeValue,
      );
      final track = AcademicTrack.values.where(
        (item) => item.id == trackValue,
      );
      if (grade.isNotEmpty && track.isNotEmpty) {
        _grade = grade.first;
        _track = track.first;
        hasScope = true;
      }
    }

    if (!mounted) return;
    setState(() {
      _hasAssignedScope = hasScope;
      _scopeLoaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_scopeLoaded) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final subjects = ref.watch(curriculumProvider);
    final combination = _hasAssignedScope
        ? subjects.where((s) => s.grade == _grade && s.track == _track).toList()
        : <CurriculumSubject>[];
    final visibleSubjects = combination.where((subject) =>
        subject.title.toLowerCase().contains(_query.trim().toLowerCase()) ||
        subject.textbookTitle.toLowerCase().contains(_query.trim().toLowerCase())).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('درس‌های من')),
      body: Stack(children: [Positioned.fill(child: AcademicBackdrop(grade: _grade, track: _track)), ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          const DanaGuide(role: 'student', message: 'پایه و رشته خودت را انتخاب کن؛ کتاب‌ها و فصل‌های همان برنامه درسی نمایش داده می‌شوند.'),
          if (_hasAssignedScope)
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                const Icon(Icons.lock_outline_rounded, color: AppColors.blue),
                const SizedBox(width: 10),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('برنامه درسی اختصاصی شما', style: AppTextStyles.h2),
                    const SizedBox(height: 4),
                    Text('پایه ${_grade.title} • ${_track.title}',
                      style: AppTextStyles.bodyMuted),
                  ],
                )),
              ]),
            )
          else
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('پایه و رشته در پروفایل دانش‌آموز ثبت نشده است.',
                    style: AppTextStyles.bodyMuted),
                  const SizedBox(height: 6),
                  Text('برای نمایش محتوای درست، اطلاعات تحصیلی حساب باید توسط مدیر یا در پروفایل تکمیل شود.',
                    style: AppTextStyles.caption),
                ],
              ),
            ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'درس‌های پایه ${_grade.title} • ${_track.title}',
                  style: AppTextStyles.h2,
                ),
              ),
              Text('${visibleSubjects.length} درس', style: AppTextStyles.caption),
            ],
          ),
          const SizedBox(height: 12),
          if (combination.isNotEmpty)
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  prefixIcon: Icon(Icons.search_rounded, color: AppColors.blue),
                  hintText: 'جست‌وجوی نام درس یا کتاب',
                ),
              ),
            ),
          const SizedBox(height: 8),
          if (combination.isEmpty)
            GlassCard(
              padding: const EdgeInsets.all(18),
              child: Text(
                _hasAssignedScope
                    ? 'برای پایه و رشته شما هنوز کتاب یا محتوای درسی ثبت نشده است.'
                    : 'پایه و رشته حساب دانش‌آموز مشخص نیست. ابتدا اطلاعات تحصیلی پروفایل را تکمیل کنید.',
                style: AppTextStyles.bodyMuted,
                textAlign: TextAlign.center,
              ),
            )
          else if (visibleSubjects.isEmpty)
            const GlassCard(padding: EdgeInsets.all(16), child: Text('درسی با این نام پیدا نشد.', textAlign: TextAlign.center, style: AppTextStyles.bodyMuted))
          else
            ...visibleSubjects.map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    onTap: () => context.push(
                      '/curriculum/subject?id=${s.id}',
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: (s.coverImageUrl ?? '').isEmpty
                              ? Container(
                                  width: 54, height: 68, alignment: Alignment.center,
                                  color: _subjectColor(s).withOpacity(.14),
                                  child: Icon(s.track.icon, color: _subjectColor(s)),
                                )
                              : s.coverImageUrl!.startsWith('http')
                                  ? Image.network(s.coverImageUrl!, width: 54, height: 68, fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const SizedBox(width: 54, height: 68, child: Icon(Icons.menu_book_rounded)))
                                  : Image.file(File(s.coverImageUrl!), width: 54, height: 68, fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const SizedBox(width: 54, height: 68, child: Icon(Icons.menu_book_rounded))),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 3),
                              Text(
                                s.textbookTitle,
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${s.chapters.length} فصل', style: AppTextStyles.caption),
                            const SizedBox(height: 4),
                            _verifiedBadge(s.verified),
                          ],
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted),
                      ],
                    ),
                  ),
                )),
          const SizedBox(height: 8),
          Text(
            'منبع رسمی: سامانه انتشارات مدرسه (chap.sch.ir). وضعیت «تأیید نشده» یعنی هنوز با منبع رسمی تطبیق داده نشده است.',
            style: AppTextStyles.caption,
            textAlign: TextAlign.center,
          ),
        ],
      )]),
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.purple.withOpacity(0.25) : AppColors.bgAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.purple : AppColors.stroke,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.purple : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _trackTile(AcademicTrack track, {required bool selected}) {
    return InkWell(
      onTap: () => setState(() => _track = track),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.blue.withOpacity(0.12) : AppColors.bgAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.blue : AppColors.stroke,
          ),
        ),
        child: Row(
          children: [
            Icon(track.icon, color: selected ? AppColors.blue : AppColors.textMuted, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                track.title,
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle_rounded, color: AppColors.blue, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _verifiedBadge(bool verified) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: verified ? AppColors.success.withOpacity(0.14) : AppColors.warning.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        verified ? 'تأیید شده' : 'تأیید نشده',
        style: AppTextStyles.caption.copyWith(
          color: verified ? AppColors.success : AppColors.warning,
        ),
      ),
    );
  }

  Color _subjectColor(CurriculumSubject s) {
    switch (s.visualStyle) {
      case 'biology': return AppColors.biology;
      case 'chemistry': return AppColors.chemistry;
      case 'physics': return AppColors.physics;
      case 'math': return AppColors.math;
      case 'humanities': return AppColors.persian;
      case 'literature': return AppColors.persian;
      case 'classic': return AppColors.blue;
      default:
        if (s.grade == AcademicGrade.grade10) {
          return switch (s.track) {
            AcademicTrack.experimental => AppColors.biology,
            AcademicTrack.math => AppColors.math,
            AcademicTrack.humanities => AppColors.persian,
          };
        }
        if (s.grade == AcademicGrade.grade11) {
          return switch (s.track) {
            AcademicTrack.experimental => AppColors.chemistry,
            AcademicTrack.math => AppColors.physics,
            AcademicTrack.humanities => AppColors.purple,
          };
        }
        return switch (s.track) {
          AcademicTrack.experimental => AppColors.glowYellow,
          AcademicTrack.math => AppColors.blue,
          AcademicTrack.humanities => AppColors.persian,
        };
    }
  }
}
