// ===== Home screen: dashboard with greeting, subjects grid, quick actions =====
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/utils/persian_date.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/section_header.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../app/providers.dart';
import '../../data/models/curriculum.dart';
import '../music/music_screen.dart';
import '../../services/offline_school_directory.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final displayName = ref.watch(displayNameProvider);
    final animationsEnabled = ref.watch(animationsProvider);
    final profileAsync = ref.watch(activeStudentProfileProvider);
    final curriculum = ref.watch(curriculumProvider);
    final musicMeta = ref.watch(musicMetaProvider);
    final profile = profileAsync.valueOrNull;
    final grade = _profileGrade(profile?['grade']);
    final track = _profileTrack(profile?['track']);
    final subjects = grade == null || track == null
        ? <CurriculumSubject>[]
        : curriculum.where((s) => s.grade == grade && s.track == track).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      children: [
        _header(context, displayName),
        const SizedBox(height: 20),
        _welcomeCard(context, ref),
        if (musicMeta.path != null) ...[
          const SizedBox(height: 14),
          _nowPlaying(context, ref, musicMeta.path!, musicMeta.title ?? 'موسیقی انتخاب‌شده', musicMeta.coverPath),
        ],
        const SizedBox(height: 24),
        SectionHeader(
          title: 'دروس',
          subtitle: grade == null || track == null
              ? 'پایه و رشته در پروفایل ثبت نشده'
              : 'پایه ${grade.title} • ${track.title}',
          trailing: TextButton(
            onPressed: () => context.push('/subjects'),
            child: const Text('همه', style: TextStyle(color: AppColors.blue)),
          ),
        ),
        const SizedBox(height: 12),
        if (profileAsync.isLoading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (grade == null || track == null)
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: const Text(
              'پایه و رشته تحصیلی در پروفایل شما ثبت نشده است. برای نمایش درس‌های درست، اطلاعات تحصیلی را تکمیل کنید.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
          )
        else if (subjects.isEmpty)
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: const Text(
              'برای این پایه و رشته هنوز درسی ثبت نشده است. درس‌ها و کتاب‌ها توسط مدیر آموزشی اضافه می‌شوند.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: subjects.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (context, i) {
              final subject = subjects[i];
              return _curriculumSubjectCard(context, subject, animationsEnabled);
            },
          ),
        const SizedBox(height: 22),
        SectionHeader(title: 'دسترسی سریع', subtitle: 'ابزارهای مطالعه'),
        const SizedBox(height: 12),
        _quickGrid(context),
        const SizedBox(height: 18),
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.info_outline_rounded, color: AppColors.blue),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'برخی قابلیت‌ها در بروزرسانی بعدی فعال می‌شوند. هر دکمه‌ای که بزنی، صفحه مرتبطش باز می‌شود.',
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _nowPlaying(
    BuildContext context,
    WidgetRef ref,
    String path,
    String title,
    String? coverPath,
  ) {
    final audio = ref.read(audioProvider);
    final player = audio.player;
    return GlassCard(
      onTap: () => context.push('/music'),
      padding: const EdgeInsets.all(12),
      borderColor: AppColors.purple.withOpacity(.35),
      gradient: LinearGradient(
        begin: Alignment.centerRight,
        end: Alignment.centerLeft,
        colors: [
          AppColors.purple.withOpacity(.20),
          AppColors.panel.withOpacity(.96),
          AppColors.blue.withOpacity(.10),
        ],
      ),
      child: StreamBuilder(
        stream: player.playerStateStream,
        builder: (context, snapshot) {
          final playing = snapshot.data?.playing ?? false;
          return Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.purple, AppColors.blue],
                  ),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: coverPath != null && File(coverPath).existsSync()
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Image.file(File(coverPath), fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.graphic_eq_rounded, color: AppColors.bg, size: 30)),
                      )
                    : const Icon(Icons.graphic_eq_rounded,
                        color: AppColors.bg, size: 30),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('در حال پخش', style: AppTextStyles.caption.copyWith(color: AppColors.blue)),
                    const SizedBox(height: 3),
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 7),
                    StreamBuilder<Duration?>(
                      stream: player.durationStream,
                      builder: (context, durationSnapshot) {
                        final duration = durationSnapshot.data;
                        return StreamBuilder<Duration>(
                          stream: player.positionStream,
                          builder: (context, positionSnapshot) {
                            final total = duration?.inMilliseconds ?? 0;
                            final current = positionSnapshot.data?.inMilliseconds ?? 0;
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: LinearProgressIndicator(
                                minHeight: 4,
                                value: total > 0 ? (current / total).clamp(0.0, 1.0) : 0,
                                backgroundColor: AppColors.bgAlt,
                                color: AppColors.blue,
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: playing ? 'مکث' : 'ادامه پخش',
                onPressed: () async {
                  if (playing) {
                    await audio.pause();
                  } else {
                    if (player.processingState.name == 'idle') {
                      final loaded = await audio.setSource(path, title: title, artworkPath: coverPath);
                      if (!loaded) return;
                    }
                    await audio.play();
                  }
                },
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.purple.withOpacity(.22),
                  foregroundColor: AppColors.blue,
                ),
                icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context, String displayName) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppColors.purple, AppColors.blue]),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.auto_awesome_rounded, color: AppColors.bg, size: 26),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('سلام، $displayName 👋', style: AppTextStyles.h1.copyWith(fontSize: 19)),
              const SizedBox(height: 3),
              Text(PersianDate.today(), style: AppTextStyles.caption),
            ],
          ),
        ),
        IconButton(
          tooltip: 'اعلان‌ها',
          onPressed: () => context.push('/notifications'),
          icon: const Icon(Icons.notifications_none_rounded,
              color: AppColors.blue, size: 26),
        ),
        IconButton(
          tooltip: 'تنظیمات',
          onPressed: () => context.push('/settings'),
          icon: const Icon(Icons.settings_rounded,
              color: AppColors.textSecondary, size: 24),
        ),
      ],
    );
  }

  Widget _welcomeCard(BuildContext context, WidgetRef ref) {
    return FutureBuilder<Map<String, String>>(
      future: OfflineSchoolDirectory().studentMessages(),
      builder: (context, snapshot) {
        final messages = snapshot.data ?? const {'welcome': 'به دانش‌یار خوش آمدی!', 'motivation': 'هر روز، یک قدم به دانایی نزدیک‌تر شو.'};
        return GlassCard(
      padding: const EdgeInsets.all(20),
      gradient: LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          AppColors.purpleDark.withOpacity(0.55),
          AppColors.panelAlt,
          AppColors.panel,
        ],
      ),
      borderColor: AppColors.purple.withOpacity(0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(messages['welcome']!, style: AppTextStyles.h1),
          const SizedBox(height: 8),
          Text(messages['motivation']!, style: AppTextStyles.bodyMuted),
          const SizedBox(height: 18),
          Row(
            children: [
              const Icon(Icons.local_fire_department_rounded,
                  color: Color(0xFFFFB45C)),
              const SizedBox(width: 6),
              const Text('ادامه مطالعه', style: AppTextStyles.body),
              const Spacer(),
              GestureDetector(
                onTap: () => context.push('/planner'),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [AppColors.purple, AppColors.blue]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text('شروع', style: AppTextStyles.button),
                ),
              ),
            ],
          ),
        ],
      ),
    );
      },
    );
  }

  Widget _curriculumSubjectCard(
    BuildContext context,
    CurriculumSubject subject,
    bool animations,
  ) {
    final color = _subjectAccent(subject);
    final effect = animations ? subject.openingEffect : 'none';
    return TweenAnimationBuilder<double>(
      key: ValueKey('${subject.id}_${subject.openingEffect}_$animations'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: effect == 'none'
          ? Duration.zero
          : const Duration(milliseconds: 620),
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) {
        final opacity = effect == 'fade' ? progress : 1.0;
        final scale = effect == 'scale' ? .78 + (.22 * progress) : 1.0;
        final offset = effect == 'slide'
            ? Offset(0, (1 - progress) * 28)
            : Offset.zero;
        final pulseScale = effect == 'pulse'
            ? .86 + (.14 * progress)
            : scale;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Opacity(
              opacity: opacity,
              child: Transform.translate(
                offset: offset,
                child: Transform.scale(scale: pulseScale, child: child),
              ),
            ),
            if (effect == 'glow' || effect == 'pulse')
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: (effect == 'pulse' ? AppColors.glowYellow : color).withOpacity(
                            .62 * math.sin(progress * math.pi),
                          ),
                          blurRadius: effect == 'pulse' ? 34 : 30,
                          spreadRadius: effect == 'pulse' ? 5 : 3,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
      child: GlassCard(
        onTap: () => context.push('/curriculum/subject?id=${Uri.encodeComponent(subject.id)}'),
        padding: const EdgeInsets.all(14),
        borderColor: color.withOpacity(.32),
        child: Stack(
          children: [
            if (effect == 'glow')
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: color.withOpacity(.12),
                          blurRadius: 18,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 54,
                  decoration: BoxDecoration(
                    color: color.withOpacity(.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _cover(subject.coverImageUrl, color, subject.track.icon),
                ),
                const Spacer(),
                Text(
                  subject.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  subject.chapters.isEmpty
                      ? 'محتوای آموزشی توسط دبیر مربوطه اضافه می‌شود'
                      : 'فصل ${subject.chapters.first.number} • ${subject.chapters.first.title}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(height: 1.5),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _cover(String? path, Color color, IconData fallback) {
    if (path == null || path.isEmpty) {
      return Icon(fallback, color: color, size: 27);
    }
    if (path.startsWith('http')) {
      return Image.network(path, fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Icon(fallback, color: color));
    }
    final file = File(path);
    return file.existsSync()
        ? Image.file(file, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Icon(fallback, color: color))
        : Icon(fallback, color: color);
  }

  Color _subjectAccent(CurriculumSubject subject) {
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

  AcademicGrade? _profileGrade(Object? value) {
    if (value is int) {
      for (final grade in AcademicGrade.values) {
        if (grade.number == value) return grade;
      }
    }
    if (value is String && value.trim().isNotEmpty) {
      return AcademicGradeX.fromId(value);
    }
    return null;
  }

  AcademicTrack? _profileTrack(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return AcademicTrackX.fromId(value);
    }
    return null;
  }

  Widget _quickGrid(BuildContext context) {
    final items = <_QuickItem>[
      _QuickItem(
          icon: Icons.calendar_month_rounded,
          title: 'برنامه‌ریزی',
          color: AppColors.blue,
          path: '/planner'),
      _QuickItem(
          icon: Icons.insights_rounded,
          title: 'پیشرفت من',
          color: AppColors.purple,
          path: '/progress'),
      _QuickItem(
          icon: Icons.flip_rounded,
          title: 'فلش‌کارت',
          color: AppColors.persian,
          path: '/flashcards'),
      _QuickItem(
          icon: Icons.functions_rounded,
          title: 'فرمول‌نامه',
          color: AppColors.math,
          path: '/formulas'),
      _QuickItem(
          icon: Icons.timer_rounded,
          title: 'تمرکز',
          color: AppColors.warning,
          path: '/focus'),
      _QuickItem(
          icon: Icons.music_note_rounded,
          title: 'موسیقی',
          color: AppColors.arabic,
          path: '/music'),
      _QuickItem(
          icon: Icons.grade_rounded,
          title: 'دفتر نمرات',
          color: AppColors.blue,
          path: '/grades'),
      _QuickItem(
          icon: Icons.event_available_rounded,
          title: 'تقویم امتحان',
          color: AppColors.purple,
          path: '/exam-calendar'),
      _QuickItem(
          icon: Icons.auto_awesome_rounded,
          title: 'دستیار آفلاین',
          color: AppColors.persian,
          path: '/study-assistant'),
      _QuickItem(
          icon: Icons.menu_book_rounded,
          title: 'درس‌های من',
          color: AppColors.purple,
          path: '/curriculum'),
      _QuickItem(
          icon: Icons.emoji_events_rounded,
          title: 'دستاوردها',
          color: const Color(0xFFFFB86B),
          path: '/achievements'),
      _QuickItem(
          icon: Icons.play_circle_outline_rounded,
          title: 'ویدیوها',
          color: AppColors.arabic,
          path: '/videos'),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.0,
      ),
      itemBuilder: (context, i) {
        final it = items[i];
        return GlassCard(
          onTap: () => context.push(it.path),
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(it.icon, color: it.color, size: 28),
              const SizedBox(height: 8),
              Text(
                it.title,
                style: AppTextStyles.caption.copyWith(fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QuickItem {
  const _QuickItem({
    required this.icon,
    required this.title,
    required this.color,
    required this.path,
  });
  final IconData icon;
  final String title;
  final Color color;
  final String path;
}
