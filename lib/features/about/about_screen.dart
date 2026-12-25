
 // ===== About screen =====
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/widgets/glass_card.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('درباره اپلیکیشن')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          Center(
            child: Container(
              width: 90,
              height: 90,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.purple, AppColors.blue],
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.purple.withOpacity(0.40),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.bg,
                size: 44,
              ),
            ),
          ),
          const SizedBox(height: 18),

          Text(
            AppConstants.appName,
            style: AppTextStyles.h1,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),

          Text(
            '${AppConstants.grade} • ${AppConstants.major}',
            style: AppTextStyles.bodyMuted,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 22),

          // اطلاعات سازنده
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('سازنده', style: AppTextStyles.bodyMuted),
                const SizedBox(height: 4),
                const Text(
                  'محمد شایان واحدی',
                  style: AppTextStyles.h2,
                ),
                const SizedBox(height: 12),
                Text('نسخه', style: AppTextStyles.bodyMuted),
                const SizedBox(height: 4),
                const Text(
                  '10.0.0',
                  style: AppTextStyles.body,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // معرفی برنامه
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'درباره دانش‌یار',
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'دانش‌یار یک سامانه آموزشی و مدیریتی برای دانش‌آموزان پایه دهم رشته علوم تجربی است. این برنامه با هدف دسترسی آسان و منظم به محتوای آموزشی، درس‌ها، جزوه‌ها، تکالیف، آزمون‌ها و ابزارهای مطالعه طراحی شده است. نسخه فعلی به‌صورت کاملاً آفلاین قابل استفاده است و امکانات آنلاین در بروزرسانی‌های آینده توسعه خواهند یافت.',
                  style: AppTextStyles.bodyMuted.copyWith(
                    height: 1.7,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // مجوزها و منابع
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مجوزها و منابع',
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                _row('Flutter', 'محمد شایان واحدی'),
                _row('Material Icons', 'محمد شایان واحدی'),
                _row('just_audio', 'محمد شایان واحدی'),
                _row('file_picker', 'محمد شایان واحدی'),
                _row('go_router', 'محمد شایان واحدی'),
                _row('shared_preferences', 'محمد شایان واحدی'),
                _row('shamsi_date', 'محمد شایان واحدی'),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // یادآوری امنیتی
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'یادآوری امنیتی',
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'رمز مدیر در نسخه فعلی یک قفل محلی است و امنیت واقعی در برابر دستکاری فایل APK فراهم نمی‌کند. برای ارائه نسخه آنلاین، احراز هویت امن سمت سرور موردنیاز است.',
                  style: AppTextStyles.caption.copyWith(
                    height: 1.7,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // حق نشر
          Center(
            child: Text(
              '© 2026 محمد شایان واحدی\nتمام حقوق محفوظ است.',
              style: AppTextStyles.caption.copyWith(
                height: 1.8,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 12),

          TextButton.icon(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('بازگشت'),
          ),
        ],
      ),
    );
  }

  Widget _row(String name, String author) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(name, style: AppTextStyles.body),
          ),
          Text(author, style: AppTextStyles.caption),
        ],
      ),
    );
  }
}
