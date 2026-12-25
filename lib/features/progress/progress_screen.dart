import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/state_widgets.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../services/storage_service.dart';
import '../tasks/tasks_screen.dart';
import '../planner/planner_screen.dart';
import '../flashcards/flashcards_screen.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});
  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  final _storage = StorageService();
  int _today = 0;
  int _week = 0;

  @override
  void initState() {
    super.initState();
    _loadFocus();
  }

  Future<void> _loadFocus() async {
    final today = await _storage.getFocusSecondsForDay(DateTime.now());
    final week = await _storage.getFocusSecondsForWeek();
    if (mounted) setState(() { _today = today; _week = week; });
  }

  String _duration(int seconds) {
    final minutes = seconds ~/ 60;
    final hours = minutes ~/ 60;
    return hours > 0 ? '$hours ساعت و ${minutes % 60} دقیقه' : '$minutes دقیقه';
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(tasksProvider);
    final plannerAsync = ref.watch(plannerProvider);
    final cardsAsync = ref.watch(flashcardsProvider);
    final tasks = tasksAsync.valueOrNull ?? [];
    final planner = plannerAsync.valueOrNull ?? [];
    final cards = cardsAsync.valueOrNull ?? [];
    final done = planner.where((e) => e.done).length;
    final remaining = planner.length - done;
    final totalMinutes = planner.where((e) => e.done).fold<int>(0, (sum, e) => sum + e.durationMinutes);
    final percent = planner.isEmpty ? 0.0 : done / planner.length;
    final now = DateTime.now();
    String dateKey(DateTime d) => '${d.year.toString().padLeft(4, "0")}-${d.month.toString().padLeft(2, "0")}-${d.day.toString().padLeft(2, "0")}';
    final todayPlans = planner.where((e) => e.date == dateKey(now)).toList();
    final weekKeys = List.generate(7, (i) => dateKey(now.subtract(Duration(days: i))));
    final weekPlans = planner.where((e) => weekKeys.contains(e.date)).toList();
    final todayDone = todayPlans.where((e) => e.done).length;
    final weekDone = weekPlans.where((e) => e.done).length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('پیشرفت من'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          _statCard('برنامه‌های تکمیل‌شده', '$done از ${planner.length}', Icons.calendar_month_rounded, AppColors.purple, percent),
          const SizedBox(height: 12),
          _statCard('برنامه‌های باقی‌مانده', '$remaining برنامه', Icons.pending_actions_rounded, AppColors.warning, planner.isEmpty ? 0.0 : remaining / planner.length),
          const SizedBox(height: 12),
          _statCard('تکالیف انجام‌شده', '${tasks.where((t) => t.done).length} از ${tasks.length}', Icons.task_alt_rounded, AppColors.blue, tasks.isEmpty ? 0.0 : tasks.where((t) => t.done).length / tasks.length),
          const SizedBox(height: 12),
          _statCard('مدت مطالعه ثبت‌شده', _duration(totalMinutes * 60), Icons.menu_book_rounded, AppColors.success, 0),
          const SizedBox(height: 12),
          GlassCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('آمار برنامه‌ریزی', style: AppTextStyles.h2),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('امروز', style: AppTextStyles.caption), Text('$todayDone از ${todayPlans.length} انجام‌شده', style: AppTextStyles.body.copyWith(color: AppColors.blue))])),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('۷ روز اخیر', style: AppTextStyles.caption), Text('$weekDone از ${weekPlans.length} انجام‌شده', style: AppTextStyles.body.copyWith(color: AppColors.purple))])),
            ]),
          ])),
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.auto_graph_rounded, color: AppColors.purple),
                  const SizedBox(width: 8),
                  Text('گزارش عملکرد هفتگی', style: AppTextStyles.h2),
                ]),
                const SizedBox(height: 8),
                Text(
                  weekPlans.isEmpty
                      ? 'برای مشاهده گزارش، برنامه‌های مطالعه را در طول هفته ثبت کن.'
                      : 'در ۷ روز اخیر ${weekDone} برنامه از ${weekPlans.length} برنامه انجام شده است (${(weekDone / weekPlans.length * 100).round()}٪).',
                  style: AppTextStyles.bodyMuted.copyWith(height: 1.6),
                ),
                const SizedBox(height: 12),
                ...List.generate(7, (i) {
                  final day = now.subtract(Duration(days: 6 - i));
                  final key = dateKey(day);
                  final entries = planner.where((e) => e.date == key).toList();
                  final completed = entries.where((e) => e.done).length;
                  final ratio = entries.isEmpty ? 0.0 : completed / entries.length;
                  final label = '${day.day}/${day.month}';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      SizedBox(width: 46, child: Text(label, style: AppTextStyles.caption)),
                      Expanded(child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 7,
                          backgroundColor: AppColors.bgAlt,
                          color: AppColors.blue,
                        ),
                      )),
                      const SizedBox(width: 10),
                      SizedBox(width: 42, child: Text('$completed/${entries.length}', textAlign: TextAlign.end, style: AppTextStyles.caption)),
                    ]),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('زمان تمرکز', style: AppTextStyles.h2),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('امروز', style: AppTextStyles.caption), Text(_duration(_today), style: AppTextStyles.h2.copyWith(color: AppColors.blue))])),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('۷ روز اخیر', style: AppTextStyles.caption), Text(_duration(_week), style: AppTextStyles.h2.copyWith(color: AppColors.purple))])),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          GlassCard(padding: const EdgeInsets.all(16), child: Row(children: [const Icon(Icons.style_rounded, color: AppColors.persian), const SizedBox(width: 10), Expanded(child: Text('فلش‌کارت‌ها: ${cards.length} کارت ثبت‌شده', style: AppTextStyles.body))])),
          const SizedBox(height: 16),
          if (tasks.isEmpty && planner.isEmpty && cards.isEmpty && _today == 0)
            const EmptyState(icon: Icons.insights_rounded, title: 'هنوز داده‌ای ثبت نشده', message: 'با ثبت برنامه، انجام فعالیت‌ها و استفاده از تایمر، آمار پیشرفتت اینجا نمایش داده می‌شود.'),
          GlassCard(padding: const EdgeInsets.all(14), child: Text('آمار بر اساس اطلاعات ذخیره‌شده روی همین دستگاه محاسبه می‌شود.', style: AppTextStyles.caption)),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color, double progress) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderColor: color.withOpacity(.2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: color.withOpacity(.14), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 22)),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: AppTextStyles.h2)),
          Text(value, style: AppTextStyles.body.copyWith(color: color, fontWeight: FontWeight.w700)),
        ]),
        if (progress > 0) ...[
          const SizedBox(height: 12),
          ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: progress.clamp(0, 1).toDouble(), minHeight: 6, backgroundColor: AppColors.bgAlt, color: color)),
        ],
      ]),
    );
  }
}
