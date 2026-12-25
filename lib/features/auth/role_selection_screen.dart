
// ===== Role selection screen =====
// First screen the user sees. Student goes straight to the app; admin enters
// the local admin login flow.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/widgets/glass_card.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../app/providers.dart';

class RoleSelectionScreen extends ConsumerWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: ref.watch(bgGradientProvider),
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 20),
                  Container(
                    width: 88,
                    height: 88,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.purple, AppColors.blue],
                      ),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.purple.withOpacity(0.45),
                          blurRadius: 24,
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
                  const SizedBox(height: 22),
                  Text(
                    AppConstants.appName,
                    style: AppTextStyles.display,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${AppConstants.grade} • ${AppConstants.major}',
                    style: AppTextStyles.bodyMuted,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 36),
                  Text(
                    'به کدام نقش وارد می‌شوی؟',
                    style: AppTextStyles.h2,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.18,
                    children: [
                      _roleGridCard(context, ref, Icons.school_rounded, 'دانش‌آموز', 'محیط آموزشی', AppColors.blue, 'student'),
                      _roleGridCard(context, ref, Icons.co_present_rounded, 'معلم', 'کلاس و تکالیف', AppColors.success, 'teacher'),
                      _roleGridCard(context, ref, Icons.fact_check_rounded, 'معاون', 'امور اجرایی مدرسه', AppColors.warning, 'deputy'),
                      _roleGridCard(context, ref, Icons.family_restroom_rounded, 'والدین', 'پیگیری وضعیت فرزند', AppColors.persian, 'parent'),
                      _roleGridCard(context, ref, Icons.admin_panel_settings_rounded, 'مدیر مدرسه', 'مدیریت مدرسه', AppColors.purple, 'school_manager'),
                      _roleGridCard(context, ref, Icons.business_rounded, 'مدیر مجموعه', 'ورود اختصاصی', AppColors.blue, 'organization_manager'),
                    ],
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'سازنده: محمد شایان واحدی',
                    style: AppTextStyles.caption,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleGridCard(BuildContext context, WidgetRef ref, IconData icon, String title, String subtitle, Color color, String role) {
    return GlassCard(
      onTap: () async {
        if (role == 'student') {
          await ref.read(roleProvider.notifier).setRole('student');
          if (context.mounted) context.go('/accounts');
        } else if (role == 'teacher') {
          await ref.read(roleProvider.notifier).setRole('teacher');
          await ref.read(activeStudentIdProvider.notifier).set(null);
          ref.read(adminAuthedProvider.notifier).state = false;
          ref.read(currentTeacherIdProvider.notifier).state = null;
          ref.read(currentDeputyIdProvider.notifier).state = null;
          if (context.mounted) context.go('/teacher');
        } else if (role == 'deputy') {
          await ref.read(roleProvider.notifier).setRole('deputy');
          await ref.read(activeStudentIdProvider.notifier).set(null);
          ref.read(adminAuthedProvider.notifier).state = false;
          ref.read(currentTeacherIdProvider.notifier).state = null;
          ref.read(currentDeputyIdProvider.notifier).state = null;
          if (context.mounted) context.go('/deputy');
        } else {
          context.go('/role/login?role=$role');
        }
      },
      padding: const EdgeInsets.all(13),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 48, height: 48, alignment: Alignment.center, decoration: BoxDecoration(color: color.withOpacity(0.14), borderRadius: BorderRadius.circular(15)), child: Icon(icon, color: color, size: 26)),
        const SizedBox(height: 9),
        Text(title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700), textAlign: TextAlign.center),
        const SizedBox(height: 3),
        Text(subtitle, style: AppTextStyles.caption.copyWith(fontSize: 10), textAlign: TextAlign.center, maxLines: 2),
      ]),
    );
  }
}
