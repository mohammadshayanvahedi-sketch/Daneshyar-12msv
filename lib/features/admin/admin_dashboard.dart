// ===== Admin dashboard: management hub =====
// Local-only admin panel. Cards are tappable; each opens a dedicated admin
// section. Sections that are not yet fully implemented open a "coming soon"
// page rather than being fake-functional.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_button.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../app/providers.dart';
import '../../core/widgets/dana_guide.dart';

class AdminDashboard extends ConsumerWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final curriculum = ref.watch(curriculumProvider);
    final subjectsCount = curriculum.length;
    final chaptersCount = curriculum
        .fold<int>(0, (acc, subject) => acc + subject.chapters.length);
    final contentCount = ref.watch(learningContentProvider).length;
    final currentRole = ref.watch(roleProvider);
    final visibleSections = currentRole == 'organization_manager' ? _sections : _sections.where((s) => s.title != 'مدیریت سطح دسترسی' && s.title != 'تنظیمات عمومی اپ' && s.title != 'مدارس و مدیران مجموعه').toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('پنل مدیریت'),
        actions: [
          IconButton(
            tooltip: 'خروج از پنل',
            icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
            onPressed: () async {
              ref.read(adminAuthedProvider.notifier).state = false;
              await ref.read(roleProvider.notifier).clear();
              if (context.mounted) context.go('/role');
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          DanaGuide(role: currentRole ?? 'school_manager', message: 'از اینجا کتاب‌ها، معلمان، گزارش‌ها و تنظیمات مدرسه را مدیریت کن.'),
          GlassCard(
            padding: const EdgeInsets.all(16),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                AppColors.purpleDark.withOpacity(0.55),
                AppColors.panel,
              ],
            ),
            borderColor: AppColors.purple.withOpacity(0.40),
            child: Row(
              children: [
                Container(
                  width: 56, height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppColors.purpleDark, AppColors.purple]),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Icons.shield_rounded, color: AppColors.bg, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('خوش آمدی به پنل مدیریت 👋',
                          style: AppTextStyles.h1.copyWith(fontSize: 18)),
                      const SizedBox(height: 4),
                      Text(ref.watch(roleProvider) == 'organization_manager' ? 'مدیر مجموعه • دسترسی کامل' : 'مدیر مدرسه • حالت آفلاین',
                          style: AppTextStyles.caption),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('آفلاین', style: AppTextStyles.caption.copyWith(color: AppColors.success)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // Stats
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.4,
            children: [
              _statCard('درس‌ها', subjectsCount.toString(), Icons.menu_book_rounded, AppColors.blue),
              _statCard('فصل‌ها', chaptersCount.toString(), Icons.collections_bookmark_rounded, AppColors.purple),
              _statCard('محتوا', contentCount.toString(), Icons.description_rounded, AppColors.warning),
              _statCard('کاربران', '—', Icons.people_rounded, AppColors.textMuted),
            ],
          ),
          const SizedBox(height: 22),
          Text('بخش‌های مدیریت', style: AppTextStyles.h2),
          const SizedBox(height: 12),
          ...visibleSections.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _sectionTile(context, s),
              )),
          const SizedBox(height: 16),
          GlassButton(
            label: 'بازگشت به حالت دانش‌آموز',
            icon: Icons.school_rounded,
            color1: AppColors.purple,
            color2: AppColors.blue,
            onPressed: () async {
              await ref.read(roleProvider.notifier).setRole('student');
              if (context.mounted) context.go('/home');
            },
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderColor: color.withOpacity(0.20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 22),
              const Spacer(),
              Text(label, style: AppTextStyles.caption),
            ],
          ),
          const SizedBox(height: 6),
          Text(value, style: AppTextStyles.h1.copyWith(color: color, fontSize: 24)),
        ],
      ),
    );
  }

  Widget _sectionTile(BuildContext context, _AdminSection s) {
    return GlassCard(
      onTap: () {
        if (s.title == 'مدارس و مدیران مجموعه') {
          context.push('/admin/schools');
        } else if (s.title == 'مدیریت معاونان') {
          context.push('/admin/deputies');
        } else if (s.title == 'مدیریت سطح دسترسی') {
          context.push('/admin/permissions');
        } else if (s.title == 'مدیریت سال تحصیلی') {
          context.push('/admin/academic-year');
        } else if (s.title == 'داشبورد آماری مدیر') {
          context.push('/admin/dashboard');
        } else if (s.title == 'گزارش‌های آموزشی') {
          context.push('/admin/reports');
        } else if (s.title == 'پشتیبان‌گیری و بازیابی') {
          context.push('/admin/backup');
        } else if (s.title == 'گزارش فعالیت‌های مدیریتی') {
          context.push('/admin/audit-log');
        } else if (s.title == 'مدیریت آزمون‌ها و سؤال‌ها') {
          context.push('/admin/exams');
        } else if (s.title == 'مدیریت درس‌ها و فصل‌ها' || s.title == 'مدیریت برنامه درسی') {
          context.push('/admin/curriculum');
        } else if (s.title == 'مدیریت جزوه‌ها و منابع') {
          context.push('/admin/content');
        } else if (s.title == 'درباره اپ و سازنده') {
          context.push('/about');
        } else if (s.title == 'مدیریت ویدیوها') {
          context.push('/admin/videos');
        } else if (s.title == 'تنظیمات پیامک') {
          context.push('/admin/sms');
        } else {
          final module = switch (s.title) {
            'مدیریت تکالیف' => 'tasks',
            'مدیریت اعلان‌ها' => 'announcements',
            'مدیریت کاربران' => 'users',
            'مدیریت دانش‌آموزان' => 'students',
            'مدیریت معلمان' => 'teachers',
            'مدیریت کلاس‌ها' => 'classes',
            'مدیریت موسیقی' => 'music',
            'تنظیمات عمومی اپ' => 'general',
            'مدیریت ظاهر و رنگ‌بندی' => 'appearance',
            'مشاهده آمار محلی' => 'stats',
            'برنامه کلاسی' => 'timetable',
            'حضور و غیاب' => 'attendance',
            'تکالیف فردا' => 'tomorrow',
            'پیام‌های دانش‌آموزان' => 'chat',
            'اتصال سرور فنوتک' => 'server',
            _ => '',
          };
          if (module.isNotEmpty) {
            context.push('/manage/$module');
          } else {
            context.push('/coming-soon?title=${Uri.encodeComponent(s.title)}&icon=${s.iconParam}');
          }
        }
      },
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: s.color.withOpacity(0.14),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(s.icon, color: s.color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(s.subtitle, style: AppTextStyles.caption),
              ],
            ),
          ),
          const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

class _AdminSection {
  const _AdminSection({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.iconParam,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final String iconParam;
}

const _sections = <_AdminSection>[
  _AdminSection(icon: Icons.domain_add_rounded, title: 'مدارس و مدیران مجموعه', subtitle: 'ساخت مدرسه و صدور کد پرسنلی اختصاصی مدیر', color: AppColors.blue, iconParam: 'school'),
  _AdminSection(icon: Icons.menu_book_rounded, title: 'مدیریت درس‌ها و فصل‌ها', subtitle: 'افزودن، ویرایش و حذف درس', color: AppColors.blue, iconParam: 'school'),
  _AdminSection(icon: Icons.picture_as_pdf_rounded, title: 'مدیریت جزوه‌ها و منابع', subtitle: 'بارگذاری جزوه و فایل', color: AppColors.purple, iconParam: 'note'),
  _AdminSection(icon: Icons.play_circle_outline_rounded, title: 'مدیریت ویدیوها', subtitle: 'افزودن و مدیریت ویدیوهای آموزشی', color: AppColors.arabic, iconParam: 'video'),
  _AdminSection(icon: Icons.menu_book_rounded, title: 'مدیریت برنامه درسی', subtitle: 'بررسی و ویرایش کاتالوگ کتاب‌های درسی', color: AppColors.purple, iconParam: 'school'),
  _AdminSection(icon: Icons.sms_rounded, title: 'تنظیمات پیامک', subtitle: 'سرویس‌دهنده پیامک غیبت والدین', color: AppColors.blue, iconParam: 'quiz'),
  _AdminSection(icon: Icons.task_alt_rounded, title: 'مدیریت تکالیف', subtitle: 'تخصیص و ویرایش تکلیف', color: AppColors.success, iconParam: 'quiz'),
  _AdminSection(icon: Icons.quiz_rounded, title: 'مدیریت آزمون‌ها و سؤال‌ها', subtitle: 'ساخت آزمون و سؤال', color: AppColors.warning, iconParam: 'quiz'),
  _AdminSection(icon: Icons.notifications_active_rounded, title: 'مدیریت اعلان‌ها', subtitle: 'ارسال اعلان محلی', color: AppColors.persian, iconParam: 'quiz'),
  _AdminSection(icon: Icons.security_rounded, title: 'مدیریت سطح دسترسی', subtitle: 'تنظیم مجوز نقش‌ها در نسخه آفلاین', color: AppColors.purple, iconParam: 'quiz'),
  _AdminSection(icon: Icons.people_outline_rounded, title: 'مدیریت کاربران', subtitle: 'فهرست کاربران ثبت‌شده', color: AppColors.english, iconParam: 'quiz'),
  _AdminSection(icon: Icons.school_rounded, title: 'مدیریت دانش‌آموزان', subtitle: 'پرونده آموزشی و کلاس دانش‌آموز', color: AppColors.blue, iconParam: 'school'),
  _AdminSection(icon: Icons.cast_for_education_rounded, title: 'مدیریت معلمان', subtitle: 'جدول معلمان، درس‌ها، کلاس‌ها و گزارش غیبت', color: AppColors.success, iconParam: 'school'),
  _AdminSection(icon: Icons.supervisor_account_rounded, title: 'مدیریت معاونان', subtitle: 'صدور کد پرسنلی، کلاس‌ها و اختیارات مستقل معاونان', color: AppColors.warning, iconParam: 'school'),
  _AdminSection(icon: Icons.meeting_room_rounded, title: 'مدیریت کلاس‌ها', subtitle: 'ساختار پایه، رشته و کلاس‌ها', color: AppColors.purple, iconParam: 'school'),
  _AdminSection(icon: Icons.music_note_rounded, title: 'مدیریت موسیقی', subtitle: 'فایل‌های صوتی مجاز', color: AppColors.arabic, iconParam: 'video'),
  _AdminSection(icon: Icons.tune_rounded, title: 'تنظیمات عمومی اپ', subtitle: 'پیکربندی اپ', color: AppColors.textSecondary, iconParam: 'quiz'),
  _AdminSection(icon: Icons.palette_rounded, title: 'مدیریت ظاهر و رنگ‌بندی', subtitle: 'تم و رنگ پس‌زمینه', color: AppColors.purple, iconParam: 'quiz'),
  _AdminSection(icon: Icons.insights_rounded, title: 'مشاهده آمار محلی', subtitle: 'آمار استفاده محلی', color: AppColors.blue, iconParam: 'quiz'),
  _AdminSection(icon: Icons.info_outline_rounded, title: 'درباره اپ و سازنده', subtitle: 'اطلاعات نسخه و سازنده', color: AppColors.textMuted, iconParam: 'quiz'),
  _AdminSection(icon: Icons.calendar_month_rounded, title: 'برنامه کلاسی', subtitle: 'ثبت برنامه برای هر پایه و رشته', color: AppColors.blue, iconParam: 'school'),
  _AdminSection(icon: Icons.fact_check_rounded, title: 'حضور و غیاب', subtitle: 'دفتر حضور، غیبت، تأخیر و گزارش روزانه', color: AppColors.success, iconParam: 'quiz'),
  _AdminSection(icon: Icons.event_note_rounded, title: 'تکالیف فردا', subtitle: 'نمایش تکالیف روز بعد برای کلاس‌ها', color: AppColors.warning, iconParam: 'quiz'),
  _AdminSection(icon: Icons.chat_rounded, title: 'پیام‌های دانش‌آموزان', subtitle: 'پیام و پاسخ مدیر', color: AppColors.purple, iconParam: 'quiz'),
  _AdminSection(icon: Icons.dns_rounded, title: 'اتصال سرور فنوتک', subtitle: 'تنظیم کلاس، سرور و پورت برای اتصال آینده', color: AppColors.arabic, iconParam: 'quiz'),
  _AdminSection(icon: Icons.calendar_month_rounded, title: 'مدیریت سال تحصیلی', subtitle: 'تعریف و انتخاب سال تحصیلی فعال', color: AppColors.blue, iconParam: 'school'),
  _AdminSection(icon: Icons.insights_rounded, title: 'داشبورد آماری مدیر', subtitle: 'نمای کلی آمار مدرسه', color: AppColors.success, iconParam: 'quiz'),
  _AdminSection(icon: Icons.assessment_rounded, title: 'گزارش‌های آموزشی', subtitle: 'گزارش وضعیت حضور و غیاب', color: AppColors.warning, iconParam: 'quiz'),
  _AdminSection(icon: Icons.backup_rounded, title: 'پشتیبان‌گیری و بازیابی', subtitle: 'خروجی و بازیابی اطلاعات محلی', color: AppColors.purple, iconParam: 'quiz'),
  _AdminSection(icon: Icons.history_rounded, title: 'گزارش فعالیت‌های مدیریتی', subtitle: 'ثبت عملیات معلمان و حضور و غیاب', color: AppColors.blue, iconParam: 'quiz'),
];
