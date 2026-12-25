// ===== Subject detail (VIP 12) =====
// Shows a subject's textbook header and its chapter/lesson structure. Lesson
// titles open the lesson reader.
import 'dart:io';
import 'dart:math' as math;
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
import '../../core/widgets/subject_symbol_overlay.dart';
import '../teacher/teacher_scope.dart';

class CurriculumSubjectScreen extends ConsumerStatefulWidget {
  const CurriculumSubjectScreen({super.key, required this.subjectId});
  final String subjectId;

  @override
  ConsumerState<CurriculumSubjectScreen> createState() => _CurriculumSubjectScreenState();
}

class _CurriculumSubjectScreenState extends ConsumerState<CurriculumSubjectScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final subjectId = widget.subjectId;
    final subjects = ref.watch(curriculumProvider);
    final animationsEnabled = ref.watch(animationsProvider);
    final matches = subjects.where((s) => s.id == subjectId);
    final subject = matches.isEmpty ? null : matches.first;
    if (ref.watch(roleProvider) == 'student') {
      final scope = ref.watch(activeStudentProfileProvider);
      if (scope.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (subject == null ||
          !studentMatchesCurriculumScope(scope.valueOrNull, subject)) {
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: const Text('دسترسی به درس')),
          body: const Center(child: Text('این درس برای پایه و رشته حساب شما در دسترس نیست.')),
        );
      }
    }

    if (subject == null) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('درس')),
        body: const Center(child: Text('این درس یافت نشد.')),
      );
    }

    final query = _query.trim().toLowerCase();
    final visibleChapters = subject.chapters.where((chapter) =>
      query.isEmpty ||
      chapter.title.toLowerCase().contains(query) ||
      chapter.lessons.any((lesson) => lesson.title.toLowerCase().contains(query))
    ).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(subject.title)),
      body: Stack(children: [Positioned.fill(child: AcademicBackdrop(grade: subject.grade, track: subject.track)), ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          const DanaGuide(role: 'student', message: 'فصل موردنظر را باز کن و روی عنوان هر درس بزن تا متن، جزوه و تصویرهای آموزشی را ببینی.'),
          _animatedBookEntry(
            subject,
            animationsEnabled,
            GlassCard(
            borderColor: _bookAccent(subject).withOpacity(0.38),
            padding: const EdgeInsets.all(16),
            gradient: LinearGradient(
              colors: [_bookAccent(subject).withOpacity(0.22), AppColors.panel],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [_bookAccent(subject).withOpacity(0.72), _bookAccent(subject)]),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(subject.track.icon, color: AppColors.bg, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(subject.title, style: AppTextStyles.h2),
                          const SizedBox(height: 4),
                          Text(
                            'پایه ${subject.grade.title} • ${subject.track.title}',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if ((subject.coverImageUrl ?? '').isNotEmpty) ...[
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: subject.coverImageUrl!.startsWith('http')
                        ? Image.network(subject.coverImageUrl!, height: 170, width: double.infinity, fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const SizedBox(height: 80, child: Icon(Icons.menu_book_rounded)))
                        : Image.file(File(subject.coverImageUrl!), height: 170, width: double.infinity, fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const SizedBox(height: 80, child: Icon(Icons.menu_book_rounded))),
                  ),
                ],
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 10),
                _infoRow('کتاب درسی', subject.textbookTitle),
                if (subject.edition != null) _infoRow('سال چاپ', subject.edition!),
                if (subject.sourceUrl != null) _infoRow('منبع رسمی', subject.sourceUrl!),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: subject.verified
                        ? AppColors.success.withOpacity(0.14)
                        : AppColors.warning.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    subject.verified ? '✓ تأیید شده با منبع رسمی' : 'وضعیت: تأیید نشده',
                    style: AppTextStyles.caption.copyWith(
                      color: subject.verified ? AppColors.success : AppColors.warning,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ),
          const SizedBox(height: 22),
          Text('فصل‌ها و درس‌ها', style: AppTextStyles.h2),
          const SizedBox(height: 10),
          if (subject.chapters.isNotEmpty)
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  prefixIcon: Icon(Icons.search_rounded, color: AppColors.blue),
                  hintText: 'جست‌وجوی نام درس یا فصل',
                ),
              ),
            ),
          const SizedBox(height: 12),
          if (subject.chapters.isEmpty)
            GlassCard(
              padding: const EdgeInsets.all(18),
              child: Text(
                'محتوای آموزشی توسط دبیر مربوطه اضافه می‌شود.',
                style: AppTextStyles.bodyMuted,
                textAlign: TextAlign.center,
              ),
            )
          else if (visibleChapters.isEmpty)
            const GlassCard(
              padding: EdgeInsets.all(16),
              child: Text('فصل یا درسی با این عبارت پیدا نشد.', textAlign: TextAlign.center),
            )
          else
            ...visibleChapters.map((chapter) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _chapterCard(context, subject, chapter, query),
                )),
        ],
      )]),
    );
  }

  Color _bookAccent(CurriculumSubject subject) {
    switch (subject.visualStyle) {
      case 'biology': return AppColors.biology;
      case 'chemistry': return AppColors.chemistry;
      case 'physics': return AppColors.physics;
      case 'math': return AppColors.math;
      case 'humanities': return AppColors.persian;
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

  Widget _animatedBookEntry(CurriculumSubject subject, bool animations, Widget child) {
    final symbolSet = subjectSymbolSetFromId(subject.symbolEffect);
    final decoratedChild = symbolSet == null || !animations
        ? child
        : Stack(
            clipBehavior: Clip.none,
            children: [
              child,
              Positioned.fill(
                child: SubjectSymbolOverlay(set: symbolSet, enabled: true),
              ),
            ],
          );
    if (!animations || subject.openingEffect == 'none') return decoratedChild;
    return TweenAnimationBuilder<double>(
      key: ValueKey('${subject.id}_${subject.openingEffect}_$animations'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 620),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        final effect = subject.openingEffect;
        final opacity = effect == 'fade' ? progress : 1.0;
        final scale = effect == 'scale' ? 0.78 + (0.22 * progress) : effect == 'pulse' ? 0.86 + (0.14 * progress) : 1.0;
        final offset = effect == 'slide'
            ? Offset(0, (1 - progress) * 34)
            : Offset.zero;
        final glow = effect == 'glow' || effect == 'pulse'
            ? <BoxShadow>[
                BoxShadow(
                  color: (effect == 'pulse' ? AppColors.glowYellow : _bookAccent(subject)).withOpacity(0.62 * math.sin(progress * math.pi)),
                  blurRadius: effect == 'pulse' ? 34 : 30,
                  spreadRadius: effect == 'pulse' ? 5 : 3,
                ),
              ]
            : const <BoxShadow>[];
        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: offset,
            child: Transform.scale(
              scale: scale,
              child: DecoratedBox(
                decoration: BoxDecoration(boxShadow: glow),
                child: decoratedChild,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: ', style: AppTextStyles.caption),
          Expanded(
            child: Text(value, style: AppTextStyles.bodyMuted),
          ),
        ],
      ),
    );
  }

  Widget _chapterCard(BuildContext context, CurriculumSubject subject, CurriculumChapter chapter, String query) {
    final visibleLessons = chapter.lessons.where((lesson) =>
      query.isEmpty ||
      chapter.title.toLowerCase().contains(query) ||
      lesson.title.toLowerCase().contains(query)
    ).toList();
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _bookAccent(subject).withOpacity(0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${chapter.number}',
                  style: AppTextStyles.body.copyWith(
                    color: _bookAccent(subject),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  chapter.title,
                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (!chapter.verified)
                Icon(Icons.info_outline_rounded, color: AppColors.warning, size: 18),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          if (visibleLessons.isEmpty)
            GlassCard(
              padding: const EdgeInsets.all(12),
              child: const Row(
                children: [
                  Icon(Icons.auto_awesome_outlined, color: AppColors.purple),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'محتوای آموزشی توسط دبیر مربوطه اضافه می‌شود.',
                      style: AppTextStyles.caption,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            const SizedBox(height: 4),
            ...visibleLessons.map((lesson) => InkWell(
                  onTap: () => context.push(
                    '/curriculum/lesson?subject=${Uri.encodeComponent(subject.id)}'
                    '&chapter=${chapter.number}'
                    '&lesson=${Uri.encodeComponent(lesson.title)}',
                  ),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                    child: Row(
                      children: [
                        Icon(Icons.play_circle_outline_rounded,
                            color: AppColors.purple, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(lesson.title, style: AppTextStyles.bodyMuted),
                        ),
                        const Icon(Icons.chevron_left_rounded,
                            color: AppColors.textMuted, size: 18),
                      ],
                    ),
                  ),
                )),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => context.push(
                  '/content?subjectId=${Uri.encodeComponent(subject.id)}&type=note&chapter=${chapter.number}',
                ),
                icon: const Icon(Icons.menu_book_rounded),
                label: const Text('جزوه و صفحات کتاب'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.push(
                  '/content?subjectId=${Uri.encodeComponent(subject.id)}&type=question&chapter=${chapter.number}',
                ),
                icon: const Icon(Icons.quiz_outlined),
                label: const Text('نمونه سؤال فصل'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
