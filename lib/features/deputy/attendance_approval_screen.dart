// ===== Deputy attendance approval (VIP 12) =====
// «گزارش حضور و غیاب» — the deputy reviews pending teacher reports, approves
// or rejects them with a reason, and can request corrections. All decisions
// are persisted with an audit trail. Approved absences are the only ones that
// may trigger parent SMS (see the SMS service).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../data/models/attendance.dart';
import '../teacher/teacher_scope.dart';

class AttendanceApprovalScreen extends ConsumerStatefulWidget {
  const AttendanceApprovalScreen({super.key});
  @override
  ConsumerState<AttendanceApprovalScreen> createState() => _AttendanceApprovalScreenState();
}

class _AttendanceApprovalScreenState extends ConsumerState<AttendanceApprovalScreen> {
  String _filter = AttendanceApprovalState.pending;

  @override
  Widget build(BuildContext context) {
    final records = ref.watch(attendanceProvider);
    final role = ref.watch(roleProvider);
    final deputyId = ref.watch(currentDeputyIdProvider);
    final deputyMatches = ref.watch(deputiesProvider).where((item) => item.id == deputyId);
    final deputy = deputyMatches.isEmpty ? null : deputyMatches.first;
    final visibleRecords = role == 'deputy'
        ? records.where((record) => deputy != null &&
            deputy.classes.any((className) =>
              normalizeClassroomScope(className) ==
              normalizeClassroomScope(record.classId))).toList()
        : records;
    final filtered = _filter == 'all'
        ? visibleRecords
        : visibleRecords.where((r) => r.approvalState == _filter).toList();
    final pendingCount = visibleRecords
        .where((r) => r.approvalState == AttendanceApprovalState.pending)
        .length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('گزارش حضور و غیاب')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
            child: GlassCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$pendingCount گزارش در انتظار تأیید',
                      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  DropdownButton<String>(
                    value: _filter,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 'pending', child: Text('در انتظار')),
                      DropdownMenuItem(value: 'approved', child: Text('تأیید شده')),
                      DropdownMenuItem(value: 'rejected', child: Text('رد شده')),
                      DropdownMenuItem(value: 'all', child: Text('همه')),
                    ],
                    onChanged: (v) => setState(() => _filter = v ?? _filter),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('گزارشی در این وضعیت وجود ندارد.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
                    itemCount: filtered.length,
                    itemBuilder: (context, i) => _recordCard(context, filtered[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _recordCard(BuildContext context, AttendanceRecord r) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        borderColor: _stateColor(r.approvalState).withOpacity(0.3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    r.studentName,
                    style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                _stateBadge(r.approvalState),
              ],
            ),
            const SizedBox(height: 8),
            _row('کلاس', r.className),
            _row('درس', r.subject),
            _row('تاریخ', r.date),
            _row('جلسه', r.session),
            _row('معلم', r.teacherName),
            _row('وضعیت', r.status),
            if (r.approvalNote != null && r.approvalNote!.isNotEmpty)
              _row('نظر', r.approvalNote!),
            if (r.approvalState == AttendanceApprovalState.pending) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _decide(context, r, AttendanceApprovalState.approved),
                      style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('تأیید'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _decide(context, r, AttendanceApprovalState.rejected),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('رد'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _decide(
    BuildContext context,
    AttendanceRecord r,
    String decision,
  ) async {
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.panel,
        title: Text(decision == AttendanceApprovalState.approved ? 'تأیید گزارش' : 'رد گزارش'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${r.studentName} • ${r.subject} • ${r.date}', style: AppTextStyles.bodyMuted),
            const SizedBox(height: 12),
            TextField(
              controller: note,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'دلیل / نکته (اختیاری)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(decision == AttendanceApprovalState.approved ? 'تأیید' : 'رد'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final now = DateTime.now().toIso8601String();
    final audit = [
      ...r.audit,
      {
        'at': now,
        'by': 'معاون',
        'action': decision,
        'note': note.text.trim(),
      },
    ];
    final updated = r.copyWith(
      approvalState: decision,
      approvalNote: note.text.trim().isEmpty ? null : note.text.trim(),
      approvedBy: 'معاون',
      approvedAt: now,
      audit: audit,
    );
    await ref.read(attendanceProvider.notifier).update(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(decision == AttendanceApprovalState.approved ? 'گزارش تأیید شد.' : 'گزارش رد شد.')),
      );
    }
    note.dispose();
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 64, child: Text(label, style: AppTextStyles.caption)),
          Expanded(child: Text(value, style: AppTextStyles.bodyMuted)),
        ],
      ),
    );
  }

  Widget _stateBadge(String state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _stateColor(state).withOpacity(0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        state,
        style: AppTextStyles.caption.copyWith(color: _stateColor(state), fontWeight: FontWeight.w700),
      ),
    );
  }

  Color _stateColor(String state) {
    switch (state) {
      case AttendanceApprovalState.approved:
        return AppColors.success;
      case AttendanceApprovalState.rejected:
        return AppColors.danger;
      case AttendanceApprovalState.correctionRequested:
        return AppColors.warning;
      default:
        return AppColors.blue;
    }
  }
}
