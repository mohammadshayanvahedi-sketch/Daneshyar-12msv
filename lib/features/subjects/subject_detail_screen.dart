// ===== Subject detail screen =====
// Shows subject identity, list of chapters, and tool tiles (notes, video,
// formulas, flashcards, sample exam). Each tile navigates to a real screen
// (or a "coming soon" page if not yet implemented).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/subject_symbol_overlay.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../app/providers.dart';
import '../../data/models/subject.dart';
import '../../data/seed/seed_data.dart';

class SubjectDetailScreen extends ConsumerWidget {
  const SubjectDetailScreen({super.key, required this.subjectId});

  final String subjectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subject = _findSubject();
    if (subject == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('یافت نشد')),
        body: const Center(child: Text('درس موردنظر پیدا نشد.')),
      );
    }
    final animationsEnabled = ref.watch(animationsProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(subject.title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          _hero(context, subject, animationsEnabled),
          const SizedBox(height: 20),
          Text('فصل‌ها', style: AppTextStyles.h2),
          const SizedBox(height: 12),
          ...subject.chapters.map((c) => _chapterTile(context, subject, c)),
          const SizedBox(height: 18),
          Text('ابزار درس', style: AppTextStyles.h2),
          const SizedBox(height: 12),
          _toolTile(
            context: context,
            icon: Icons.picture_as_pdf_rounded,
            title: 'جزوه‌ها',
            subtitle: 'جزوه‌های ثبت‌شده برای این درس',
            color: subject.color,
            onTap: () => context.push(
              '/content?subjectId=${Uri.encodeComponent(subject.id)}&type=note',
            ),
          ),
          _toolTile(
            context: context,
            icon: Icons.play_circle_outline_rounded,
            title: 'آموزش ویدیویی',
            subtitle: 'در بروزرسانی بعدی اضافه می‌شود',
            color: subject.color,
            onTap: () => context.push(
              '/coming-soon?title=${Uri.encodeComponent('آموزش ویدیویی — ${subject.title}')}&icon=video',
            ),
          ),
          _toolTile(
            context: context,
            icon: Icons.functions_rounded,
            title: 'فرمول‌نامه / نکات',
            subtitle: 'فهرست فرمول‌ها و نکات کلیدی',
            color: subject.color,
            onTap: () => context.push('/formulas'),
          ),
          _toolTile(
            context: context,
            icon: Icons.flip_rounded,
            title: 'فلش‌کارت',
            subtitle: 'مرور با کارت پرسش/پاسخ',
            color: subject.color,
            onTap: () => context.push('/flashcards'),
          ),
          _toolTile(
            context: context,
            icon: Icons.quiz_rounded,
            title: 'نمونه سؤالات',
            subtitle: 'سؤالات ثبت‌شده برای این درس',
            color: subject.color,
            onTap: () => context.push(
              '/content?subjectId=${Uri.encodeComponent(subject.id)}&type=question',
            ),
          ),
        ],
      ),
    );
  }

  Subject? _findSubject() {
    for (final s in SeedData.subjects()) {
      if (s.id == subjectId) return s;
    }
    return null;
  }

  Widget _hero(BuildContext context, Subject s, bool animations) {
    return GlassCard(
      padding: const EdgeInsets.all(18),
      borderColor: s.color.withOpacity(0.40),
      gradient: LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          s.color.withOpacity(0.18),
          AppColors.panelAlt,
          AppColors.panel,
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: SubjectSymbolOverlay(
              set: _symbolSet(s.id),
              enabled: animations,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2, right: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: s.color.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(s.icon, color: s.color, size: 30),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.title, style: AppTextStyles.h1),
                          const SizedBox(height: 4),
                          Text(s.chapterIntro,
                              style: AppTextStyles.caption),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'به صفحه ${s.title} خوش اومدی. فهرست فصل‌ها و ابزارهای کمکی این درس رو ببین. برای دیدن محتوای ثبت‌شده، یکی از فصل‌ها را انتخاب کن.',
                  style: AppTextStyles.bodyMuted.copyWith(height: 1.7),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chapterTile(BuildContext context, Subject s, Chapter c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        onTap: () => context.push(
          '/content?subjectId=${Uri.encodeComponent(s.id)}&type=lesson&chapter=${c.number}',
        ),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: s.color.withOpacity(0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                c.number.toString(),
                style: AppTextStyles.body.copyWith(
                  fontWeight: FontWeight.bold,
                  color: s.color,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('فصل ${c.number}: ${c.title}',
                      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(c.summary, style: AppTextStyles.caption),
                ],
              ),
            ),
            const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  Widget _toolTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withOpacity(0.14),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: AppTextStyles.caption),
                ],
              ),
            ),
            const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  SubjectSymbolSet _symbolSet(String id) {
    switch (id) {
      case 'biology':
        return SubjectSymbolSet.biology;
      case 'chemistry':
        return SubjectSymbolSet.chemistry;
      case 'physics':
        return SubjectSymbolSet.physics;
      case 'math':
        return SubjectSymbolSet.math;
      case 'persian':
        return SubjectSymbolSet.persian;
      case 'arabic':
        return SubjectSymbolSet.arabic;
      case 'english':
        return SubjectSymbolSet.english;
      default:
        return SubjectSymbolSet.math;
    }
  }
}
