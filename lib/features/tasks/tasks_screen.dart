// ===== Tasks screen: list, add, mark done, delete =====
// Locally persisted via SharedPreferences. Empty state when no tasks exist.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/persian_date.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/state_widgets.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../data/models/subject.dart';
import '../../data/models/task.dart';
import '../../data/seed/seed_data.dart';
import '../../app/providers.dart';
import '../../services/storage_service.dart';

final tasksProvider =
    StateNotifierProvider<TasksNotifier, AsyncValue<List<Task>>>((ref) {
  ref.watch(activeStudentIdProvider);
  return TasksNotifier(ref.watch(storageProvider));
});

class TasksNotifier extends StateNotifier<AsyncValue<List<Task>>> {
  TasksNotifier(this._storage) : super(const AsyncValue.loading()) {
    _load();
  }

  final StorageService _storage;

  Future<void> _load() async {
    try {
      final tasks = await _storage.getTasks();
      if (!mounted) return;
      state = AsyncValue.data(tasks);
    } catch (e, st) {
      if (!mounted) return;
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> add(Task t) async {
    final current = state.value ?? [];
    final next = [...current, t];
    state = AsyncValue.data(next);
    await _storage.saveTasks(next);
  }

  Future<void> toggleDone(String id) async {
    final current = state.value ?? [];
    final next = current
        .map((t) => t.id == id ? t.copyWith(done: !t.done) : t)
        .toList();
    state = AsyncValue.data(next);
    await _storage.saveTasks(next);
  }

  Future<void> delete(String id) async {
    final current = state.value ?? [];
    final next = current.where((t) => t.id != id).toList();
    state = AsyncValue.data(next);
    await _storage.saveTasks(next);
  }
}

class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(tasksProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('تکالیف'),
        actions: [
          IconButton(
            tooltip: 'افزودن تکلیف',
            icon: const Icon(Icons.add_rounded, color: AppColors.blue),
            onPressed: () => _showAddSheet(context, ref),
          ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(message: e.toString()),
        data: (tasks) {
          if (tasks.isEmpty) {
            return EmptyState(
              icon: Icons.task_alt_rounded,
              title: 'تکلیفی ثبت نشده',
              message: 'با دکمه «+» یک تکلیف جدید اضافه کن.',
              action: GlassButton(
                label: 'افزودن تکلیف',
                icon: Icons.add_rounded,
                onPressed: () => _showAddSheet(context, ref),
              ),
            );
          }
          final open = tasks.where((t) => !t.done).toList();
          final done = tasks.where((t) => t.done).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
            children: [
              if (open.isNotEmpty) ...[
                Text('باز (${open.length})', style: AppTextStyles.h2),
                const SizedBox(height: 8),
                ...open.map((t) => _taskTile(context, ref, t)),
              ],
              if (done.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text('انجام‌شده (${done.length})', style: AppTextStyles.h2),
                const SizedBox(height: 8),
                ...done.map((t) => _taskTile(context, ref, t)),
              ],
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.purple,
        foregroundColor: AppColors.bg,
        onPressed: () => _showAddSheet(context, ref),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _taskTile(BuildContext context, WidgetRef ref, Task t) {
    final subject = SeedData.subjects().firstWhere(
      (s) => s.id == t.subjectId,
      orElse: () => SeedData.subjects().first,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        borderColor: subject.color.withOpacity(0.18),
        child: Row(
          children: [
            GestureDetector(
              onTap: () =>
                  ref.read(tasksProvider.notifier).toggleDone(t.id),
              child: Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.done ? subject.color : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: t.done ? subject.color : AppColors.stroke),
                ),
                child: t.done
                    ? const Icon(Icons.check_rounded, size: 18, color: AppColors.bg)
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.title,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w700,
                      decoration: t.done ? TextDecoration.lineThrough : null,
                      color: t.done ? AppColors.textMuted : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(subject.icon, size: 14, color: subject.color),
                      const SizedBox(width: 4),
                      Text(subject.title, style: AppTextStyles.caption),
                      const SizedBox(width: 10),
                      const Icon(Icons.calendar_today_rounded,
                          size: 12, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text(PersianDate.toPersianDigits(
                          '${t.dueDate.year}/${t.dueDate.month.toString().padLeft(2, '0')}/${t.dueDate.day.toString().padLeft(2, '0')}'), style: AppTextStyles.caption),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'حذف',
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.danger, size: 22),
              onPressed: () async {
                final ok = await _confirmDelete(context);
                if (ok) ref.read(tasksProvider.notifier).delete(t.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف تکلیف'),
        content: const Text('آیا از حذف این تکلیف مطمئنی؟ این کار قابل بازگشت نیست.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  void _showAddSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return _AddTaskSheet(parentRef: ref);
      },
    );
  }
}

class _AddTaskSheet extends StatefulWidget {
  const _AddTaskSheet({required this.parentRef});
  final WidgetRef parentRef;

  @override
  State<_AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<_AddTaskSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  Subject? _subject;
  DateTime? _due;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final subjects = SeedData.subjects();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20, 16, 20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.stroke,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('تکلیف جدید', style: AppTextStyles.h1, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(hintText: 'عنوان تکلیف'),
              validator: (v) => AppValidators.required(v, fieldName: 'عنوان'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descCtrl,
              decoration: const InputDecoration(hintText: 'توضیحات (اختیاری)'),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<Subject>(
              value: _subject,
              decoration: const InputDecoration(hintText: 'درس'),
              items: subjects
                  .map((s) => DropdownMenuItem(
                        value: s,
                        child: Row(
                          children: [
                            Icon(s.icon, color: s.color, size: 20),
                            const SizedBox(width: 8),
                            Text(s.title),
                          ],
                        ),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _subject = v),
              validator: (v) => v == null ? 'درس را انتخاب کن.' : null,
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2024),
                  lastDate: DateTime(2030),
                );
                if (picked != null) setState(() => _due = picked);
              },
              child: InputDecorator(
                decoration: const InputDecoration(hintText: 'تاریخ تحویل'),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded,
                        color: AppColors.textSecondary, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      _due == null
                          ? 'انتخاب تاریخ'
                          : PersianDate.toPersianDigits(
                              '${_due!.year}/${_due!.month.toString().padLeft(2, '0')}/${_due!.day.toString().padLeft(2, '0')}'),
                      style: AppTextStyles.bodyMuted,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            GlassButton(
              label: 'افزودن',
              icon: Icons.check_rounded,
              onPressed: () async {
                if (!(_formKey.currentState?.validate() ?? false)) return;
                if (_due == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تاریخ تحویل را انتخاب کن.')),
                  );
                  return;
                }
                final task = Task(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  subjectId: _subject!.id,
                  title: _titleCtrl.text.trim(),
                  dueDate: _due!,
                  description: _descCtrl.text.trim(),
                );
                await widget.parentRef.read(tasksProvider.notifier).add(task);
                if (!context.mounted) return;
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
