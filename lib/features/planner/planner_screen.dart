
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/state_widgets.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../data/models/planner.dart';
import '../../data/seed/seed_data.dart';
import '../../app/providers.dart';
import '../../services/storage_service.dart';

final plannerProvider =
    StateNotifierProvider<PlannerNotifier, AsyncValue<List<PlannerEntry>>>(
  (ref) { ref.watch(activeStudentIdProvider); return PlannerNotifier(ref.watch(storageProvider)); },
);

class PlannerNotifier extends StateNotifier<AsyncValue<List<PlannerEntry>>> {
  PlannerNotifier(this._storage) : super(const AsyncValue.loading()) {
    _load();
  }

  final StorageService _storage;

  Future<void> _load() async {
    try {
      final List<PlannerEntry> list = await _storage.getPlanner();
      if (mounted) state = AsyncValue.data(list);
    } catch (e, st) {
      if (mounted) state = AsyncValue.error(e, st);
    }
  }

  Future<void> _save(List<PlannerEntry> list) async {
    state = AsyncValue.data(list);
    await _storage.savePlanner(list);
  }

  Future<void> toggle(String id) async {
    final List<PlannerEntry> list = <PlannerEntry>[
      ...(state.value ?? <PlannerEntry>[]),
    ];

    final i = list.indexWhere((e) => e.id == id);
    if (i < 0) return;

    list[i] = list[i].copyWith(done: !list[i].done);
    await _save(list);
  }

  Future<void> add(PlannerEntry e) async {
    final List<PlannerEntry> list = <PlannerEntry>[
      ...(state.value ?? <PlannerEntry>[]),
      e,
    ];

    await _save(list);
  }

  Future<void> update(PlannerEntry e) async {
    final List<PlannerEntry> list = <PlannerEntry>[
      ...(state.value ?? <PlannerEntry>[]),
    ];

    final i = list.indexWhere((x) => x.id == e.id);
    if (i < 0) return;

    list[i] = e;
    await _save(list);
  }

  Future<void> delete(String id) async {
    final List<PlannerEntry> list =
        (state.value ?? <PlannerEntry>[])
            .where((e) => e.id != id)
            .toList();

    await _save(list);
  }
}

class PlannerScreen extends ConsumerWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(plannerProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('برنامه‌ریزی'),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.purple,
        foregroundColor: AppColors.bg,
        onPressed: () => _edit(context, ref),
        child: const Icon(Icons.add_rounded),
      ),
      body: async.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(message: e.toString()),
        data: (entries) {
          if (entries.isEmpty) {
            return EmptyState(
              icon: Icons.calendar_month_rounded,
              title: 'برنامه‌ای ثبت نشده',
              message: 'برای ساخت برنامه مطالعه، دکمه + را بزن.',
              action: GlassButton(
                label: 'افزودن برنامه',
                icon: Icons.add_rounded,
                onPressed: () => _edit(context, ref),
              ),
            );
          }

          final sorted = [...entries]
            ..sort(
              (a, b) => ('${a.date}${a.time}')
                  .compareTo('${b.date}${b.time}'),
            );

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 90),
            children: [
              ...sorted.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () =>
                              ref.read(plannerProvider.notifier).toggle(e.id),
                          child: Container(
                            width: 27,
                            height: 27,
                            decoration: BoxDecoration(
                              color: e.done
                                  ? AppColors.success
                                  : Colors.transparent,
                              border: Border.all(
                                color: e.done
                                    ? AppColors.success
                                    : AppColors.stroke,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: e.done
                                ? const Icon(
                                    Icons.check,
                                    color: AppColors.bg,
                                    size: 17,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.title,
                                style: AppTextStyles.body.copyWith(
                                  fontWeight: FontWeight.w700,
                                  decoration: e.done
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${_subject(e.subjectId)} • '
                                '${e.date.isEmpty ? e.day : e.date} • '
                                '${e.time}'
                                '${e.endTime.isEmpty ? '' : ' تا ${e.endTime}'} • '
                                '${e.durationMinutes} دقیقه',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'ویرایش',
                          onPressed: () => _edit(context, ref, entry: e),
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: AppColors.blue,
                          ),
                        ),
                        IconButton(
                          tooltip: 'حذف',
                          onPressed: () => _confirmDelete(context, ref, e),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static String _subject(String id) {
    return SeedData.subjects()
        .firstWhere(
          (s) => s.id == id,
          orElse: () => SeedData.subjects().first,
        )
        .title;
  }

  static Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    PlannerEntry e,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('حذف برنامه'),
        content: Text('برنامه «${e.title}» حذف شود؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('انصراف'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await ref.read(plannerProvider.notifier).delete(e.id);
    }
  }

  static Future<void> _edit(
    BuildContext context,
    WidgetRef ref, {
    PlannerEntry? entry,
  }) async {
    final title = TextEditingController(text: entry?.title ?? '');
    final duration = TextEditingController(
      text: (entry?.durationMinutes ?? 45).toString(),
    );
    final note = TextEditingController(text: entry?.note ?? '');

    String subject = entry?.subjectId ?? 'biology';

    DateTime date =
        DateTime.tryParse(entry?.date ?? '') ?? DateTime.now();

    TimeOfDay start =
        _parseTime(entry?.time) ?? const TimeOfDay(hour: 16, minute: 0);

    TimeOfDay end =
        _parseTime(entry?.endTime) ?? const TimeOfDay(hour: 16, minute: 45);

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(entry == null ? 'برنامه جدید' : 'ویرایش برنامه'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  decoration: const InputDecoration(
                    labelText: 'عنوان فعالیت',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: subject,
                  decoration: const InputDecoration(labelText: 'درس'),
                  items: SeedData.subjects()
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text(s.title),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => set(() => subject = v ?? subject),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تاریخ'),
                  subtitle: Text('${date.year}/${date.month}/${date.day}'),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );

                    if (d != null) set(() => date = d);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('ساعت شروع'),
                  subtitle: Text(start.format(ctx)),
                  trailing: const Icon(Icons.access_time),
                  onTap: () async {
                    final t = await showTimePicker(
                      context: ctx,
                      initialTime: start,
                    );

                    if (t != null) set(() => start = t);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('ساعت پایان'),
                  subtitle: Text(end.format(ctx)),
                  trailing: const Icon(Icons.access_time),
                  onTap: () async {
                    final t = await showTimePicker(
                      context: ctx,
                      initialTime: end,
                    );

                    if (t != null) set(() => end = t);
                  },
                ),
                TextField(
                  controller: duration,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'مدت مطالعه (دقیقه)',
                  ),
                ),
                TextField(
                  controller: note,
                  decoration: const InputDecoration(
                    labelText: 'یادداشت (اختیاری)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );

    if (result == true && title.text.trim().isNotEmpty) {
      final mins = int.tryParse(duration.text) ?? 0;

      final dateText =
          '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';

      final t = PlannerEntry(
        id: entry?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        day: _weekday(date.weekday),
        date: dateText,
        time: _fmt(start),
        endTime: _fmt(end),
        title: title.text.trim(),
        subjectId: subject,
        done: entry?.done ?? false,
        note: note.text.trim(),
        durationMinutes: mins < 0 ? 0 : mins,
      );

      if (entry == null) {
        await ref.read(plannerProvider.notifier).add(t);
      } else {
        await ref.read(plannerProvider.notifier).update(t);
      }
    }

    title.dispose();
    duration.dispose();
    note.dispose();
  }

  static TimeOfDay? _parseTime(String? s) {
    if (s == null || !s.contains(':')) return null;

    final p = s.split(':');
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);

    if (h == null ||
        m == null ||
        h < 0 ||
        h > 23 ||
        m < 0 ||
        m > 59) {
      return null;
    }

    return TimeOfDay(hour: h, minute: m);
  }

  static String _fmt(TimeOfDay t) {
    return '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}';
  }

  static String _weekday(int d) {
    return [
      '',
      'دوشنبه',
      'سه‌شنبه',
      'چهارشنبه',
      'پنجشنبه',
      'جمعه',
      'شنبه',
      'یکشنبه',
    ][d];
  }
}
