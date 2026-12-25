// ===== Attendance entry (VIP 12) =====
// A teacher records present/absent/late/justified for the students of one of
// their assigned classes. Duplicate prevention is enforced by the storage
// layer (student + class + date + session). Rows start in "pending" state and
// only reach the parent SMS flow after deputy approval.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../data/models/attendance.dart';
import '../../data/models/teacher.dart';
import '../../data/models/curriculum.dart';
import 'teacher_scope.dart';

class AttendanceEntryScreen extends ConsumerStatefulWidget {
  const AttendanceEntryScreen({
    super.key,
    required this.teacherId,
    required this.className,
  });

  final String teacherId;
  final String className;

  @override
  ConsumerState<AttendanceEntryScreen> createState() => _AttendanceEntryScreenState();
}

class _AttendanceEntryScreenState extends ConsumerState<AttendanceEntryScreen> {
  final List<Map<String, dynamic>> _rows = [];
  String _session = 'جلسه ۱';
  String _subject = '';
  bool _saving = false;
  bool _unauthorized = false;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    await ref.read(teachersProvider.notifier).reload();
    final assigned = ref.read(teachersProvider).where((t) => t.id == widget.teacherId);
    if (assigned.isEmpty ||
        !assigned.first.isActive ||
        !assigned.first.permissions.contains('attendance') ||
        !assigned.first.classes.contains(widget.className)) {
      if (mounted) setState(() => _unauthorized = true);
      return;
    }
    final profiles = await ref.read(storageProvider).getStudentProfiles();
    if (!mounted) return;
    // Only students whose profile matches this class (or all students when the
    // class is not tagged on profiles).
    final students = profiles.where((p) {
      final cls = (p['classroom'] as String? ?? '');
      final grade = (p['grade'] ?? '').toString();
      final track = (p['track'] ?? '').toString();
      final teacher = assigned.first;
      final gradeMatches = teacherAllowedGrades(teacher).any((g) => g.number.toString() == grade);
      final trackMatches = teacherAllowedTracks(teacher).any((t) => t.id == track);
      return cls == widget.className && gradeMatches && trackMatches;
    }).toList();

    setState(() {
      _rows.clear();
      for (final s in students) {
        _rows.add({
          'id': s['id'],
          'name': '${s['firstName'] ?? ''} ${s['lastName'] ?? ''}'.trim(),
          'status': AttendanceStatus.present,
        });
      }
    });
  }

  Future<void> _submit() async {
    final teacherMatches = ref.read(teachersProvider)
        .where((t) => t.id == widget.teacherId);
    final teacher = teacherMatches.isEmpty ? null : teacherMatches.first;
    if (teacher == null) {
      _message('حساب معلم یافت نشد.');
      return;
    }
    if (_rows.isEmpty) {
      _message('هیچ دانش‌آموزی برای ثبت حضور وجود ندارد.');
      return;
    }
    if (_subject.trim().isEmpty) {
      _message('موضوع/درس جلسه را وارد کنید.');
      return;
    }

    setState(() => _saving = true);
    final notifier = ref.read(attendanceProvider.notifier);
    final today = DateTime.now().toIso8601String().substring(0, 10);
    var saved = 0;
    var duplicates = 0;

    for (final row in _rows) {
      final record = AttendanceRecord(
        id: '${DateTime.now().microsecondsSinceEpoch}_${saved}_${row['id']}',
        studentId: row['id'] as String,
        studentName: row['name'] as String,
        classId: widget.className,
        className: widget.className,
        teacherId: widget.teacherId,
        teacherName: teacher.fullName,
        schoolId: '',
        date: today,
        session: _session,
        subject: _subject.trim(),
        status: row['status'] as String,
        createdAt: DateTime.now().toIso8601String(),
      );
      final created = await notifier.add(record);
      if (created != null) {
        saved++;
      } else {
        duplicates++;
      }
    }

    if (!mounted) return;
    setState(() => _saving = false);
    _message(
      '$saved رکورد ثبت شد'
      '${duplicates > 0 ? ' • $duplicates رکورد تکراری نادیده گرفته شد' : ''}.',
    );
    if (context.mounted) context.pop();
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text('ثبت حضور • ${widget.className}')),
      body: _unauthorized
          ? const Center(child: Text('این کلاس به حساب معلم تخصیص داده نشده است.'))
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
            child: GlassCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    decoration: const InputDecoration(labelText: 'درس / موضوع جلسه'),
                    onChanged: (v) => _subject = v,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _session,
                    decoration: const InputDecoration(labelText: 'جلسه'),
                    items: [
                      for (var i = 1; i <= 10; i++)
                        DropdownMenuItem(value: 'جلسه $i', child: Text('جلسه $i')),
                    ],
                    onChanged: (v) => setState(() => _session = v ?? _session),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _rows.isEmpty
                ? const Center(child: Text('دانش‌آموزی برای این کلاس یافت نشد.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                    itemCount: _rows.length,
                    itemBuilder: (context, i) {
                      final row = _rows[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GlassCard(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  row['name'] as String,
                                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                              _statusDropdown(row),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.purple,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.bg),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(_saving ? 'در حال ثبت...' : 'ثبت حضور و غیاب'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusDropdown(Map<String, dynamic> row) {
    final current = row['status'] as String;
    return DropdownButton<String>(
      value: current,
      underline: const SizedBox.shrink(),
      style: AppTextStyles.bodyMuted,
      items: [
        for (final s in AttendanceStatus.all)
          DropdownMenuItem(
            value: s,
            child: Text(s, style: TextStyle(color: _statusColor(s))),
          ),
      ],
      onChanged: (v) => setState(() => row['status'] = v),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case AttendanceStatus.present:
        return AppColors.success;
      case AttendanceStatus.absent:
        return AppColors.danger;
      case AttendanceStatus.late:
        return AppColors.warning;
      case AttendanceStatus.justified:
        return AppColors.blue;
      default:
        return AppColors.textSecondary;
    }
  }
}
