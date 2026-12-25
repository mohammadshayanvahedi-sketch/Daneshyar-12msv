import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/dana_guide.dart';

class WorkspaceDashboard extends ConsumerWidget {
  const WorkspaceDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(roleProvider) ?? 'parent';
    final title = _titles[role] ?? 'فضای کاربری';
    final permissions = ref.watch(rolePermissionsProvider);
    final roleModules = permissions[role] ?? <String>{};
    final items = (_items[role] ?? _items['parent']!).where((item) => roleModules.contains(item.route.split('/').last)).toList();
    if (role == 'parent') {
      items.insert(0, const _WorkspaceItem('اتصال پرونده فرزند', 'ثبت نام و کلاس برای مشاهده اطلاعات مرتبط', '/parent/link', Icons.family_restroom_rounded, AppColors.persian));
      items.insert(1, const _WorkspaceItem('داشبورد والدین', 'مشاهده حضور، غیبت و نمرات فرزندان', '/parent/dashboard', Icons.dashboard_rounded, AppColors.blue));
    }
    if (role == 'teacher') {
      items.insert(0, const _WorkspaceItem('پنل معلم', 'کلاس‌ها، دانش‌آموزان و ثبت حضور', '/teacher', Icons.cast_for_education_rounded, AppColors.success));
    }
    if (role == 'deputy') {
      items.insert(0, const _WorkspaceItem('گزارش حضور و غیاب', 'تأیید یا رد گزارش‌های معلمان', '/attendance/approval', Icons.fact_check_rounded, AppColors.success));
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(title),
        actions: [IconButton(tooltip: 'خروج', onPressed: () async { ref.read(adminAuthedProvider.notifier).state = false; await ref.read(roleProvider.notifier).clear(); if (context.mounted) context.go('/role'); }, icon: const Icon(Icons.logout_rounded, color: AppColors.danger))],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 28), children: [
        DanaGuide(role: role, message: role == 'teacher' ? 'از پنل معلم تکلیف بساز و حضور کلاس را ثبت کن.' : role == 'deputy' ? 'گزارش‌های حضور و غیاب را بررسی و تأیید کن.' : 'برای مشاهده اطلاعات فرزند، ابتدا پرونده او را متصل کن.'),
        GlassCard(padding: const EdgeInsets.all(16), gradient: LinearGradient(colors: [AppColors.purpleDark.withOpacity(.5), AppColors.panel]), child: Row(children: [
          const Icon(Icons.dashboard_customize_rounded, color: AppColors.blue, size: 36),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('دانش‌یار نسخه ۱۱ VIP', style: AppTextStyles.h2), const SizedBox(height: 4), Text('$title • حالت آفلاین', style: AppTextStyles.caption)])),
          const Icon(Icons.cloud_off_rounded, color: AppColors.warning),
        ])),
        const SizedBox(height: 18),
        Text('دسترسی‌های شما', style: AppTextStyles.h2),
        const SizedBox(height: 12),
        if (items.isEmpty) GlassCard(padding: const EdgeInsets.all(18), child: Text('در حال حاضر دسترسی فعالی برای این نقش تعریف نشده است. با مدیر مجموعه تماس بگیر.', style: AppTextStyles.bodyMuted, textAlign: TextAlign.center)),
        ...items.map((item) => Padding(padding: const EdgeInsets.only(bottom: 10), child: GlassCard(onTap: () => context.push(item.route), padding: const EdgeInsets.all(15), child: Row(children: [Container(width: 44, height: 44, decoration: BoxDecoration(color: item.color.withOpacity(.14), borderRadius: BorderRadius.circular(13)), child: Icon(item.icon, color: item.color)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(item.title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)), const SizedBox(height: 3), Text(item.subtitle, style: AppTextStyles.caption)])), const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted)])))),
        const SizedBox(height: 10),
        Text('اطلاعات این نسخه فقط روی همین دستگاه ذخیره می‌شود. برای استفاده چنددستگاهی باید سرور آنلاین راه‌اندازی شود.', style: AppTextStyles.caption, textAlign: TextAlign.center),
      ]),
    );
  }
}

class _WorkspaceItem {
  const _WorkspaceItem(this.title, this.subtitle, this.route, this.icon, this.color);
  final String title, subtitle, route;
  final IconData icon;
  final Color color;
}

const _titles = {'teacher':'پنل معلم', 'deputy':'پنل معاون', 'parent':'پنل والدین'};
const _items = <String, List<_WorkspaceItem>>{
  'teacher': [
    _WorkspaceItem('تکالیف و فعالیت‌ها', 'ثبت و پیگیری تکالیف کلاس', '/manage/tasks', Icons.task_alt_rounded, AppColors.success),
    _WorkspaceItem('حضور و غیاب', 'ثبت وضعیت حضور دانش‌آموزان', '/manage/attendance', Icons.fact_check_rounded, AppColors.blue),
    _WorkspaceItem('برنامه کلاسی', 'مشاهده برنامه کلاس‌ها', '/manage/timetable', Icons.calendar_month_rounded, AppColors.purple),
    _WorkspaceItem('اطلاعیه‌ها', 'اطلاع‌رسانی به دانش‌آموزان', '/manage/announcements', Icons.notifications_active_rounded, AppColors.warning),
    _WorkspaceItem('پیام‌ها', 'ارتباط با خانواده‌ها و مدیریت', '/manage/chat', Icons.chat_rounded, AppColors.persian),
    _WorkspaceItem('اتصال به سرور', 'تنظیم و آزمایش ارتباط سرور مدرسه', '/manage/server', Icons.dns_rounded, AppColors.blue),
  ],
  'deputy': [
    _WorkspaceItem('مدیریت کاربران و کلاس‌ها', 'فهرست و سازمان‌دهی کلاس‌ها', '/manage/users', Icons.groups_rounded, AppColors.blue),
    _WorkspaceItem('حضور و غیاب', 'پیگیری وضعیت حضور', '/manage/attendance', Icons.fact_check_rounded, AppColors.success),
    _WorkspaceItem('برنامه کلاسی', 'مدیریت برنامه هفتگی', '/manage/timetable', Icons.calendar_month_rounded, AppColors.purple),
    _WorkspaceItem('اطلاعیه‌ها', 'اطلاع‌رسانی مدرسه', '/manage/announcements', Icons.notifications_active_rounded, AppColors.warning),
    _WorkspaceItem('گزارش‌های محلی', 'نمای کلی اطلاعات ثبت‌شده', '/manage/stats', Icons.insights_rounded, AppColors.persian),
    _WorkspaceItem('اتصال به سرور', 'تنظیم و آزمایش ارتباط سرور مدرسه', '/manage/server', Icons.dns_rounded, AppColors.blue),
  ],
  'parent': [
    _WorkspaceItem('وضعیت حضور و غیاب', 'پیگیری حضور فرزند', '/manage/attendance', Icons.fact_check_rounded, AppColors.success),
    _WorkspaceItem('تکالیف', 'مشاهده تکالیف ثبت‌شده', '/manage/tasks', Icons.task_alt_rounded, AppColors.blue),
    _WorkspaceItem('برنامه کلاسی', 'مشاهده برنامه هفتگی', '/manage/timetable', Icons.calendar_month_rounded, AppColors.purple),
    _WorkspaceItem('اطلاعیه‌ها', 'اخبار و اطلاعیه‌های مدرسه', '/manage/announcements', Icons.notifications_active_rounded, AppColors.warning),
    _WorkspaceItem('پیام به مدرسه', 'ارسال پیام و پیگیری پاسخ', '/manage/chat', Icons.chat_rounded, AppColors.persian),
  ],
};
