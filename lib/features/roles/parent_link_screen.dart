import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../services/parent_child_service.dart';

/// v11: the parent links a child by verifying that child's real student
/// account (username + password). Only verified children's data is shown,
/// read-only. The old manual name/class link of v10 is no longer used.
class ParentLinkScreen extends ConsumerStatefulWidget {
  const ParentLinkScreen({super.key});
  @override
  ConsumerState<ParentLinkScreen> createState() => _ParentLinkScreenState();
}

class _ParentLinkScreenState extends ConsumerState<ParentLinkScreen> {
  final _service = ParentChildService();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  List<ChildSummary> _children = [];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final children = await _service.loadChildSummaries();
    if (mounted) setState(() { _children = children; _loading = false; });
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _verifyAndLink() async {
    if (_busy) return;
    if (_username.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'نام کاربری و رمز فرزند را وارد کن.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    final profile = await _service.verifyAndLinkChild(
      _username.text,
      _password.text,
    );
    if (!mounted) return;
    if (profile == null) {
      setState(() {
        _busy = false;
        _error = 'هیچ حساب دانش‌آموزی با این نام کاربری و رمز روی این دستگاه پیدا نشد.';
      });
      return;
    }
    _username.clear();
    _password.clear();
    await _load();
    if (mounted) {
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('اتصال فرزند تأیید و ذخیره شد.'),
      ));
    }
  }

  Future<void> _unlink(ChildSummary child) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.panel,
        title: const Text('قطع اتصال فرزند'),
        content: Text(
            'اتصال «${child.fullName}» قطع شود؟ اطلاعات دانش‌آموز حذف نمی‌شود؛ فقط این گوشی دیگر به آن دسترسی نخواهد داشت.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('قطع اتصال')),
        ],
      ),
    );
    if (ok != true) return;
    await _service.unlinkChild(child.id);
    await _load();
  }

  String _statusLabel(String status) => status;

  Color _statusColor(String status) {
    switch (status) {
      case 'حاضر':
        return AppColors.success;
      case 'غایب':
        return AppColors.danger;
      case 'با تأخیر':
        return Colors.orange;
      default:
        return AppColors.blue;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(
      title: const Text('اتصال پرونده فرزند'),
      leading: IconButton(onPressed: () => context.go('/workspace'), icon: const Icon(Icons.arrow_back_rounded)),
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(padding: const EdgeInsets.all(18), children: [
              GlassCard(padding: const EdgeInsets.all(15), child: Text(
                'برای دیدن اطلاعات فرزند، حساب دانش‌آموزی او را با نام کاربری و رمز تأیید کن. پس از تأیید، فقط نمره‌ها، حضور و غیاب و کارنامه همان فرزند نمایش داده می‌شود؛ اطلاعات سایر دانش‌آموزان هرگز قابل مشاهده نیست.',
                style: AppTextStyles.bodyMuted.copyWith(height: 1.7))),
              const SizedBox(height: 14),
              GlassCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('تأیید و اتصال فرزند', style: AppTextStyles.h2),
                const SizedBox(height: 12),
                TextField(
                  controller: _username,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'نام کاربری حساب دانش‌آموز فرزند',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  obscureText: _obscure,
                  onSubmitted: (_) => _verifyAndLink(),
                  decoration: InputDecoration(
                    labelText: 'رمز حساب فرزند',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: AppTextStyles.caption.copyWith(color: AppColors.danger)),
                ],
                const SizedBox(height: 16),
                GlassButton(
                  label: _busy ? 'در حال بررسی...' : 'تأیید و اتصال',
                  icon: Icons.verified_user_rounded,
                  color1: AppColors.purple,
                  color2: AppColors.blue,
                  onPressed: _verifyAndLink,
                  enabled: !_busy,
                ),
              ])),
              const SizedBox(height: 18),
              Text('فرزندان تأییدشده (${_children.length})', style: AppTextStyles.h2),
              const SizedBox(height: 8),
              if (_children.isEmpty)
                GlassCard(padding: const EdgeInsets.all(16), child: Text(
                  'هنوز هیچ فرزندی تأیید نشده است. حساب دانش‌آموز فرزند باید قبلاً روی همین دستگاه ساخته شده باشد.',
                  style: AppTextStyles.bodyMuted)),
              ..._children.map(_buildChildCard),
            ]),
          ),
  );

  Widget _buildChildCard(ChildSummary child) {
    final avg = child.gradeAverage;
    final attendance = child.attendanceByStatus;
    final attendanceTotal = attendance.values.fold(0, (a, b) => a + b);
    final present = attendance['حاضر'] ?? 0;
    final presencePercent =
        attendanceTotal == 0 ? null : (present / attendanceTotal * 100);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.verified_rounded, color: AppColors.success, size: 22),
            const SizedBox(width: 8),
            Expanded(child: Text(child.fullName.isEmpty ? child.username : child.fullName,
                style: AppTextStyles.h2)),
            IconButton(
              onPressed: () => _unlink(child),
              icon: const Icon(Icons.link_off_rounded, color: AppColors.danger),
              tooltip: 'قطع اتصال',
            ),
          ]),
          Text('نام کاربری: ${child.username}', style: AppTextStyles.caption),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GlassCard(padding: const EdgeInsets.all(12), child: Column(children: [
              Text('میانگین', style: AppTextStyles.caption),
              const SizedBox(height: 4),
              Text(avg == null ? '—' : avg.toStringAsFixed(2),
                  style: AppTextStyles.h1.copyWith(color: AppColors.blue)),
              Text('از ۲۰', style: AppTextStyles.caption),
            ]))),
            const SizedBox(width: 8),
            Expanded(child: GlassCard(padding: const EdgeInsets.all(12), child: Column(children: [
              Text('نمره‌ها', style: AppTextStyles.caption),
              const SizedBox(height: 4),
              Text('${child.gradeEntries.length}',
                  style: AppTextStyles.h1.copyWith(color: AppColors.purple)),
              Text('ثبت‌شده', style: AppTextStyles.caption),
            ]))),
            const SizedBox(width: 8),
            Expanded(child: GlassCard(padding: const EdgeInsets.all(12), child: Column(children: [
              Text('حضور', style: AppTextStyles.caption),
              const SizedBox(height: 4),
              Text(presencePercent == null ? '—' : '${presencePercent.toStringAsFixed(0)}٪',
                  style: AppTextStyles.h1.copyWith(color: AppColors.success)),
              Text('$attendanceTotal جلسه', style: AppTextStyles.caption),
            ]))),
          ]),
          const SizedBox(height: 12),
          Text('ریز نمره‌ها', style: AppTextStyles.h2.copyWith(fontSize: 14)),
          if (child.gradeEntries.isEmpty)
            Padding(padding: const EdgeInsets.only(top: 6), child:
                Text('نمره‌ای ثبت نشده است.', style: AppTextStyles.bodyMuted)),
          ...child.gradeEntries.reversed.take(5).map((g) => Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(children: [
              Expanded(child: Text(
                '${g['title'] ?? ''}',
                style: AppTextStyles.body,
                overflow: TextOverflow.ellipsis,
              )),
              Text('${g['score'] ?? ''} / ${g['maxScore'] ?? 20}',
                  style: AppTextStyles.body.copyWith(color: AppColors.blue, fontWeight: FontWeight.bold)),
            ]),
          )),
          const SizedBox(height: 10),
          Text('حضور و غیاب اخیر', style: AppTextStyles.h2.copyWith(fontSize: 14)),
          if (child.attendanceRecords.isEmpty)
            Padding(padding: const EdgeInsets.only(top: 6), child:
                Text('رکوردی برای این فرزند ثبت نشده است.', style: AppTextStyles.bodyMuted)),
          ...child.attendanceRecords.reversed.take(5).map((a) => Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(children: [
              Expanded(child: Text(
                '${a['subject'] ?? a['session'] ?? ''}',
                style: AppTextStyles.body,
                overflow: TextOverflow.ellipsis,
              )),
              Text(_statusLabel((a['status'] ?? '').toString()),
                  style: AppTextStyles.body.copyWith(
                    color: _statusColor((a['status'] ?? '').toString()),
                    fontWeight: FontWeight.bold,
                  )),
            ]),
          )),
        ],
      )),
    );
  }
}
