import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/dana_guide.dart';
import '../../core/widgets/glass_card.dart';
import '../../data/models/deputy.dart';

class DeputyDashboard extends ConsumerStatefulWidget {
  const DeputyDashboard({super.key});

  @override
  ConsumerState<DeputyDashboard> createState() => _DeputyDashboardState();
}

class _DeputyDashboardState extends ConsumerState<DeputyDashboard> {
  final _code = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _username = TextEditingController();
  final _phone = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _first.dispose();
    _last.dispose();
    _username.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_busy) return;
    if (_code.text.trim().isEmpty ||
        _first.text.trim().isEmpty ||
        _last.text.trim().isEmpty ||
        _username.text.trim().isEmpty) {
      setState(() => _error = 'کد پرسنلی، نام، نام خانوادگی و نام کاربری را وارد کنید.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      final deputy = await ref.read(v12StorageProvider).authenticateDeputyByPersonnelCode(
        personnelCode: _code.text,
        firstName: _first.text,
        lastName: _last.text,
        username: _username.text,
        phone: _phone.text,
      );
      if (!mounted) return;
      if (deputy == null || !deputy.isActive) {
        setState(() {
          _error = 'کد پرسنلی یا مشخصات معتبر نیست؛ با مدیر مدرسه هماهنگ کنید.';
          _busy = false;
        });
        return;
      }
      await ref.read(deputiesProvider.notifier).reload();
      if (!mounted) return;
      await ref.read(activeStudentIdProvider.notifier).set(null);
      ref.read(currentDeputyIdProvider.notifier).state = deputy.id;
      ref.read(currentTeacherIdProvider.notifier).state = null;
      await ref.read(roleProvider.notifier).setRole('deputy');
      if (!mounted) return;
      context.go('/deputy/panel?id=${Uri.encodeComponent(deputy.id)}');
    } catch (_) {
      if (mounted) setState(() {
        _error = 'ورود انجام نشد. دوباره تلاش کنید.';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('ورود معاون'),
        leading: IconButton(onPressed: () async { await ref.read(roleProvider.notifier).clear(); if (context.mounted) context.go('/role'); }, icon: const Icon(Icons.arrow_back_rounded)),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: GlassCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.supervisor_account_rounded, color: AppColors.warning, size: 52),
                  const SizedBox(height: 12),
                  Text('ثبت‌نام و ورود اختصاصی معاون', style: AppTextStyles.h2, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text('کد پرسنلی را مدیر صادر می‌کند؛ نام کاربری را خودتان هنگام ثبت‌نام انتخاب کنید.', style: AppTextStyles.bodyMuted, textAlign: TextAlign.center),
                  const SizedBox(height: 18),
                  TextField(controller: _code, decoration: const InputDecoration(labelText: 'کد پرسنلی صادرشده توسط مدیر')),
                  const SizedBox(height: 10),
                  TextField(controller: _first, decoration: const InputDecoration(labelText: 'نام')),
                  const SizedBox(height: 10),
                  TextField(controller: _last, decoration: const InputDecoration(labelText: 'نام خانوادگی')),
                  const SizedBox(height: 10),
                  TextField(controller: _username, decoration: const InputDecoration(labelText: 'نام کاربری دلخواه')),
                  const SizedBox(height: 10),
                  TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'شماره تماس (اختیاری)')),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: AppTextStyles.caption.copyWith(color: AppColors.danger)),
                  ],
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _busy ? null : _signIn,
                    icon: const Icon(Icons.login_rounded),
                    label: Text(_busy ? 'در حال بررسی...' : 'ثبت‌نام / ورود'),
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

class DeputyPanelScreen extends ConsumerWidget {
  const DeputyPanelScreen({super.key, required this.deputyId});
  final String deputyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deputies = ref.watch(deputiesProvider);
    final matches = deputies.where((item) => item.id == deputyId);
    final deputy = matches.isEmpty ? null : matches.first;
    if (deputy == null || !deputy.isActive) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('پنل معاون')),
        body: const Center(child: Text('حساب معاون در دسترس نیست یا غیرفعال شده است.')),
      );
    }

    final modules = <String, (String, IconData, String)>{
      'attendance': ('تأیید حضور و غیاب', Icons.fact_check_rounded, '/attendance/approval'),
      'students': ('مدیریت دانش‌آموزان', Icons.school_rounded, '/manage/students'),
      'teachers': ('پرونده معلمان', Icons.cast_for_education_rounded, '/manage/teachers'),
      'classes': ('مدیریت کلاس‌ها', Icons.meeting_room_rounded, '/manage/classes'),
      'stats': ('گزارش‌ها', Icons.analytics_rounded, '/manage/stats'),
      'announcements': ('اطلاعیه‌ها', Icons.campaign_rounded, '/manage/announcements'),
      'timetable': ('برنامه کلاسی', Icons.calendar_month_rounded, '/manage/timetable'),
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('معاون • ${deputy.fullName}'),
        actions: [
          IconButton(
            tooltip: 'خروج',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              ref.read(currentDeputyIdProvider.notifier).state = null;
              await ref.read(roleProvider.notifier).clear();
              if (context.mounted) context.go('/role');
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          const DanaGuide(role: 'deputy', message: 'دسترسی‌های این پنل را مدیر مدرسه برای حساب شما تعیین کرده است.'),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(deputy.fullName, style: AppTextStyles.h2),
                const SizedBox(height: 6),
                Text('کد پرسنلی: ${deputy.personnelCode}', style: AppTextStyles.caption),
                Text('نام کاربری: ${deputy.username}', style: AppTextStyles.caption),
                Text('کلاس‌های تحت پوشش: ${deputy.classes.isEmpty ? 'تعیین نشده' : deputy.classes.join('، ')}', style: AppTextStyles.caption),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...modules.entries.where((entry) => deputy.permissions.contains(entry.key)).map((entry) =>
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                onTap: () => context.push(entry.value.$3),
                padding: const EdgeInsets.all(15),
                child: Row(children: [
                  Icon(entry.value.$2, color: AppColors.warning, size: 26),
                  const SizedBox(width: 12),
                  Expanded(child: Text(entry.value.$1, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700))),
                  const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted),
                ]),
              ),
            ),
          ),
          if (deputy.permissions.isEmpty)
            const GlassCard(
              padding: EdgeInsets.all(18),
              child: Text('هنوز اختیاری برای این حساب فعال نشده است. با مدیر مدرسه هماهنگ کنید.', textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }
}
