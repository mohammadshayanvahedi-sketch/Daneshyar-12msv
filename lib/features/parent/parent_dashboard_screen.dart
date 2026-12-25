// ===== Parent dashboard (VIP 12) =====
// Shows only verified, linked children (via the existing parent-child link).
// Parents see attendance (approved absences), grades and reports for their own
// children only — never other students' data.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../data/models/attendance.dart';
import '../../services/parent_child_service.dart';

class ParentDashboardScreen extends ConsumerStatefulWidget {
  const ParentDashboardScreen({super.key});
  @override
  ConsumerState<ParentDashboardScreen> createState() => _ParentDashboardScreenState();
}

class _ParentDashboardScreenState extends ConsumerState<ParentDashboardScreen> {
  List<ChildSummary> _children = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final service = ParentChildService();
    final children = await service.loadChildSummaries();
    if (!mounted) return;
    setState(() {
      _children = children;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final attendance = ref.watch(attendanceProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('پنل والدین')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
              children: [
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  gradient: LinearGradient(
                    colors: [AppColors.purpleDark.withOpacity(0.5), AppColors.panel],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.family_restroom_rounded, color: AppColors.persian, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('فرزندان متصل', style: AppTextStyles.h2),
                            const SizedBox(height: 4),
                            Text('فقط فرزندان تأییدشده قابل مشاهده هستند', style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (_children.isEmpty)
                  GlassCard(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      'هنوز فرزندی به این حساب والدین متصل نشده است. از بخش «اتصال پرونده فرزند» اقدام کنید.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMuted,
                    ),
                  )
                else
                  ..._children.map((child) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _childCard(context, child, attendance),
                      )),
              ],
            ),
    );
  }

  Widget _childCard(BuildContext context, ChildSummary child, List<AttendanceRecord> attendance) {
    final childAttendance = attendance.where((a) => a.studentId == child.id).toList();
    final approvedAbsences = childAttendance
        .where((a) => a.isApproved && a.isAbsence)
        .toList();

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.blue.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.child_care_rounded, color: AppColors.blue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(child.fullName, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                    Text('@${child.username}', style: AppTextStyles.caption),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 8),
          _statRow('حضور و غیاب تأییدشده', '${childAttendance.length} رکورد'),
          _statRow('غیبت‌های تأییدشده', '${approvedAbsences.length} مورد'),
          _statRow('میانگین', child.gradeAverage != null ? child.gradeAverage!.toStringAsFixed(2) : '—'),
          const SizedBox(height: 10),
          if (approvedAbsences.isNotEmpty) ...[
            Text('غیبت‌های تأییدشده', style: AppTextStyles.h2),
            const SizedBox(height: 8),
            ...approvedAbsences.take(5).map((a) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.event_busy_rounded, color: AppColors.danger, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${a.subject} • ${a.date}',
                          style: AppTextStyles.bodyMuted,
                        ),
                      ),
                      Text(a.status, style: AppTextStyles.caption.copyWith(color: AppColors.danger)),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _statRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.bodyMuted)),
          Text(value, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
