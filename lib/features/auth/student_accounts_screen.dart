import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_button.dart';
import '../../data/models/curriculum.dart';
import '../achievements/achievements_screen.dart';

class StudentAccountsScreen extends ConsumerStatefulWidget {
  const StudentAccountsScreen({super.key, this.forceChooser = false});
  final bool forceChooser;
  @override
  ConsumerState<StudentAccountsScreen> createState() => _StudentAccountsScreenState();
}

class _StudentAccountsScreenState extends ConsumerState<StudentAccountsScreen> {
  List<Map<String, dynamic>> _profiles = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await ref.read(storageProvider).getStudentProfiles();
    final active = await ref.read(storageProvider).getActiveStudentId();
    if (!mounted) return;
    if (active != null && data.any((p) => p['id'] == active) && !widget.forceChooser) { context.go('/home'); return; }
    setState(() { _profiles = data; _loading = false; });
  }

  Future<void> _create() async {
    final first = TextEditingController();
    final last = TextEditingController();
    final user = TextEditingController();
    final pass = TextEditingController();
    final school = TextEditingController();
    final classroom = TextEditingController();
    final parentPhone = TextEditingController();
    AcademicGrade? grade;
    AcademicTrack? track;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.panel,
          title: const Text('ساخت حساب دانش‌آموز'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: first, decoration: const InputDecoration(labelText: 'نام')),
                TextField(controller: last, decoration: const InputDecoration(labelText: 'نام خانوادگی')),
                TextField(controller: user, decoration: const InputDecoration(labelText: 'نام کاربری')),
                TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'رمز عبور')),
                const SizedBox(height: 14),
                Text('پایه تحصیلی', style: AppTextStyles.caption),
                const SizedBox(height: 6),
                DropdownButtonFormField<AcademicGrade>(
                  value: grade,
                  decoration: const InputDecoration(isDense: true),
                  items: [
                    for (final g in AcademicGrade.values)
                      DropdownMenuItem(value: g, child: Text(g.title)),
                  ],
                  onChanged: (v) => setDialogState(() => grade = v ?? grade),
                ),
                const SizedBox(height: 10),
                Text('رشته تحصیلی', style: AppTextStyles.caption),
                const SizedBox(height: 6),
                DropdownButtonFormField<AcademicTrack>(
                  value: track,
                  decoration: const InputDecoration(isDense: true),
                  items: [
                    for (final t in AcademicTrack.values)
                      DropdownMenuItem(value: t, child: Text(t.title)),
                  ],
                  onChanged: (v) => setDialogState(() => track = v ?? track),
                ),
                const SizedBox(height: 10),
                TextField(controller: school, decoration: const InputDecoration(labelText: 'مدرسه (اختیاری)')),
                TextField(controller: classroom, decoration: const InputDecoration(labelText: 'کلاس (اختیاری)')),
                TextField(controller: parentPhone, decoration: const InputDecoration(labelText: 'تلفن والد (اختیاری)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ساخت حساب')),
          ],
        ),
      ),
    );
    if (ok == true) {
      if (first.text.trim().isEmpty || user.text.trim().isEmpty || pass.text.length < 4 || grade == null || track == null) {
        _message('نام، نام کاربری، رمز حداقل ۴ حرفی، پایه و رشته تحصیلی را تکمیل کنید.');
      } else {
        try {
          final profile = await ref.read(storageProvider).createStudentProfile(
            firstName: first.text, lastName: last.text,
            username: user.text, password: pass.text,
            grade: grade!.number,
            track: track!.id,
            school: school.text.trim().isEmpty ? null : school.text.trim(),
            classroom: classroom.text.trim().isEmpty ? null : classroom.text.trim(),
            parentPhone: parentPhone.text.trim().isEmpty ? null : parentPhone.text.trim(),
          );
          await ref.read(activeStudentIdProvider.notifier).set(profile['id'] as String);
          final firstAchievement = daneshyarAchievements.firstWhere((item) => item.id == 'account_created');
          final unlocked = await AchievementService().unlock(profile['id'] as String, firstAchievement.id);
          if (mounted && unlocked) AchievementToast.show(context, firstAchievement);
          if (mounted) context.go('/home');
        } catch (e) { _message(e.toString().replaceFirst('Exception: ', '')); }
      }
    }
    first.dispose(); last.dispose(); user.dispose(); pass.dispose();
    school.dispose(); classroom.dispose(); parentPhone.dispose();
  }


  Future<void> _deleteProfile(String id) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.panel,
      title: const Text('حذف حساب'),
      content: const Text('این حساب و اطلاعات آموزشی ذخیره‌شده مخصوص آن حذف می‌شود. ادامه می‌دهی؟'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف', style: TextStyle(color: AppColors.danger))),
      ],
    ));
    if (ok == true) {
      final profiles = await ref.read(storageProvider).getStudentProfiles();
      Map<String, dynamic>? target;
      for (final item in profiles) { if (item['id'] == id) { target = item; break; } }
      final photoPath = target?['photoPath'] as String? ?? '';
      if (photoPath.isNotEmpty) {
        try { final file = File(photoPath); if (await file.exists()) await file.delete(); } catch (_) {}
      }
      await ref.read(storageProvider).deleteStudentProfile(id);
      final active = await ref.read(storageProvider).getActiveStudentId();
      await ref.read(activeStudentIdProvider.notifier).set(active);
      await _load();
      if (active == null && mounted) context.go('/role');
    }
  }

  Future<void> _login() async {
    final user = TextEditingController();
    final pass = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.panel,
        title: const Text('ورود به حساب'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: user, decoration: const InputDecoration(labelText: 'نام کاربری')),
          TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'رمز عبور')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ورود')),
        ],
      ),
    );
    if (ok == true) {
      final profile = await ref.read(storageProvider).loginStudentProfile(user.text, pass.text);
      if (profile == null) {
        _message('نام کاربری یا رمز عبور درست نیست.');
      } else {
        await ref.read(activeStudentIdProvider.notifier).set(profile['id'] as String);
        if (mounted) context.go('/home');
      }
    }
    user.dispose(); pass.dispose();
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('حساب‌های دانش‌آموزی'),
        leading: IconButton(
          tooltip: 'بازگشت به انتخاب نقش',
          onPressed: () async {
            await ref.read(activeStudentIdProvider.notifier).set(null);
            await ref.read(roleProvider.notifier).clear();
            if (context.mounted) context.go('/role');
          },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(
        padding: const EdgeInsets.all(18),
        children: [
          GlassCard(padding: const EdgeInsets.all(16), child: Column(children: [
            const Icon(Icons.people_alt_rounded, color: AppColors.purple, size: 42),
            const SizedBox(height: 8),
            Text('پروفایل مستقل برای هر دانش‌آموز', style: AppTextStyles.h2),
            const SizedBox(height: 6),
            Text('اطلاعات برنامه‌ریزی، نمرات، تایمر و گزارش هر حساب روی همین دستگاه جداگانه ذخیره می‌شود.', textAlign: TextAlign.center, style: AppTextStyles.caption),
          ])),
          const SizedBox(height: 16),
          if (_profiles.isNotEmpty) ...[
            Text('حساب‌های موجود', style: AppTextStyles.h2),
            const SizedBox(height: 10),
            ..._profiles.map((p) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                onTap: _login,
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  const CircleAvatar(backgroundColor: AppColors.purple, child: Icon(Icons.person, color: AppColors.bg)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${p['firstName'] ?? ''} ${p['lastName'] ?? ''}', style: AppTextStyles.body),
                    Text('@${p['username'] ?? ''}', style: AppTextStyles.caption),
                  ])),
                  IconButton(
                    tooltip: 'حذف حساب',
                    onPressed: () => _deleteProfile(p['id'] as String),
                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                  ),
                  const Icon(Icons.login_rounded, color: AppColors.blue),
                ]),
              ),
            )),
            const SizedBox(height: 8),
            GlassButton(label: 'ورود با نام کاربری و رمز', icon: Icons.login, color1: AppColors.blue, color2: AppColors.purple, onPressed: _login),
            const SizedBox(height: 12),
          ] else
            const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Text('هنوز حسابی ساخته نشده است.', textAlign: TextAlign.center)),
          GlassButton(label: 'ساخت حساب جدید', icon: Icons.person_add_alt_1_rounded, color1: AppColors.purple, color2: AppColors.blue, onPressed: _create),
          const SizedBox(height: 18),
          Text('حساب‌ها فقط روی همین گوشی در دسترس‌اند و با حذف داده‌های برنامه ممکن است پاک شوند.', style: AppTextStyles.caption, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
