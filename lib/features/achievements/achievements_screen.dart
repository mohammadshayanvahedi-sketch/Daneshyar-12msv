import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';

class DaneshyarAchievement {
  const DaneshyarAchievement({
    required this.id,
    required this.title,
    required this.description,
    required this.howToEarn,
    required this.icon,
    required this.color,
  });

  final String id;
  final String title;
  final String description;
  final String howToEarn;
  final IconData icon;
  final Color color;
}

const daneshyarAchievements = <DaneshyarAchievement>[
  DaneshyarAchievement(
    id: 'account_created',
    title: 'شروع مسیر دانش‌یار',
    description: 'اولین حساب دانش‌آموزی ساخته شد.',
    howToEarn: 'با ساخت اولین حساب دانش‌آموزی در این دستگاه باز می‌شود.',
    icon: Icons.emoji_events_rounded,
    color: Color(0xFFFFB86B),
  ),
  DaneshyarAchievement(
    id: 'first_task',
    title: 'قدم اول برنامه‌ریزی',
    description: 'اولین فعالیت برنامه‌ریزی‌شده ثبت شد.',
    howToEarn: 'با افزودن اولین فعالیت در بخش برنامه‌ریزی باز می‌شود.',
    icon: Icons.event_note_rounded,
    color: AppColors.blue,
  ),
  DaneshyarAchievement(
    id: 'first_focus',
    title: 'اولین تمرکز',
    description: 'اولین جلسه تمرکز کامل شد.',
    howToEarn: 'با تکمیل نخستین جلسه تایمر تمرکز باز می‌شود.',
    icon: Icons.timer_rounded,
    color: AppColors.purple,
  ),
  DaneshyarAchievement(
    id: 'first_exam',
    title: 'آمادهٔ سنجش',
    description: 'اولین آزمون ثبت شد.',
    howToEarn: 'با ثبت اولین آزمون یا نتیجه آزمون باز می‌شود.',
    icon: Icons.quiz_rounded,
    color: Color(0xFFFF5CA8),
  ),
  DaneshyarAchievement(
    id: 'study_streak_3',
    title: 'سه روز پیوسته',
    description: 'سه روز پیاپی فعالیت آموزشی ثبت شد.',
    howToEarn: 'با ثبت فعالیت آموزشی در سه روز متوالی باز می‌شود.',
    icon: Icons.local_fire_department_rounded,
    color: Color(0xFFFF8B68),
  ),
];

class AchievementService {
  static String _key(String studentId) => 'daneshyar_achievements_$studentId';

  Future<Set<String>> unlockedIds(String studentId) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_key(studentId)) ?? const <String>[]).toSet();
  }

  Future<bool> unlock(String studentId, String achievementId) async {
    if (studentId.isEmpty ||
        !daneshyarAchievements.any((item) => item.id == achievementId)) {
      return false;
    }
    final prefs = await SharedPreferences.getInstance();
    final ids = (prefs.getStringList(_key(studentId)) ?? <String>[]).toSet();
    if (!ids.add(achievementId)) return false;
    await prefs.setStringList(_key(studentId), ids.toList());
    return true;
  }
}

class AchievementToast {
  static void show(BuildContext context, DaneshyarAchievement achievement) {
    final overlay = Overlay.of(context);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _AchievementToastCard(
        achievement: achievement,
        onDismiss: () => entry.remove(),
      ),
    );
    overlay.insert(entry);
    Future<void>.delayed(const Duration(seconds: 4), () {
      if (entry.mounted) entry.remove();
    });
  }
}

class _AchievementToastCard extends StatefulWidget {
  const _AchievementToastCard({
    required this.achievement,
    required this.onDismiss,
  });
  final DaneshyarAchievement achievement;
  final VoidCallback onDismiss;

  @override
  State<_AchievementToastCard> createState() => _AchievementToastCardState();
}

class _AchievementToastCardState extends State<_AchievementToastCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _slide = Tween<Offset>(
      begin: const Offset(1.15, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 12,
      right: 12,
      child: Material(
        color: Colors.transparent,
        child: SlideTransition(
          position: _slide,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 330),
            decoration: BoxDecoration(
              color: AppColors.panelAlt,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: widget.achievement.color.withOpacity(.8)),
              boxShadow: [
                BoxShadow(
                  color: widget.achievement.color.withOpacity(.24),
                  blurRadius: 22,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [widget.achievement.color, AppColors.purple],
                      ),
                    ),
                    child: Icon(widget.achievement.icon, color: AppColors.bg, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('دستاورد جدید باز شد!', style: TextStyle(
                          color: AppColors.blue, fontWeight: FontWeight.bold, fontSize: 12,
                        )),
                        const SizedBox(height: 3),
                        Text(widget.achievement.title, style: const TextStyle(
                          color: AppColors.textPrimary, fontWeight: FontWeight.bold,
                        )),
                        Text('برای دیدن همه دستاوردها وارد بخش دستاوردها شو.',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 10)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onDismiss,
                    icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary, size: 18),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentId = ref.watch(activeStudentIdProvider);
    if (studentId == null || studentId.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('دستاوردها')),
        body: const Center(child: Text('برای مشاهده دستاوردها ابتدا وارد حساب دانش‌آموزی شو.')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('دستاوردهای من')),
      body: FutureBuilder<Set<String>>(
        future: AchievementService().unlockedIds(studentId),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final unlocked = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              GlassCard(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFB86B), size: 42),
                    const SizedBox(width: 12),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('مجموعه افتخارات', style: AppTextStyles.h2),
                        Text('${unlocked.length} از ${daneshyarAchievements.length} دستاورد باز شده',
                          style: AppTextStyles.caption),
                      ],
                    )),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              for (final item in daneshyarAchievements)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    padding: const EdgeInsets.all(14),
                    borderColor: unlocked.contains(item.id)
                        ? item.color.withOpacity(.55)
                        : AppColors.stroke,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: item.color.withOpacity(unlocked.contains(item.id) ? .18 : .07),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(item.icon,
                            color: unlocked.contains(item.id) ? item.color : AppColors.textMuted),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Expanded(child: Text(item.title, style: AppTextStyles.body)),
                              Icon(
                                unlocked.contains(item.id) ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
                                size: 17,
                                color: unlocked.contains(item.id) ? AppColors.success : AppColors.textMuted,
                              ),
                            ]),
                            const SizedBox(height: 4),
                            Text(item.description, style: AppTextStyles.caption),
                            const SizedBox(height: 7),
                            Text('روش دریافت: ${item.howToEarn}',
                              style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
                          ],
                        )),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
