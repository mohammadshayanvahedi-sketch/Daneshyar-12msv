import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_button.dart';

class RolePermissionsScreen extends ConsumerWidget {
  const RolePermissionsScreen({super.key});

  static const roles = <String, String>{'teacher': 'معلم', 'deputy': 'معاون', 'parent': 'والدین'};
  static const modules = <String, String>{
    'users': 'فهرست کاربران', 'students': 'دانش‌آموزان', 'teachers': 'معلمان', 'classes': 'کلاس‌ها',
    'tasks': 'تکالیف', 'attendance': 'حضور و غیاب', 'timetable': 'برنامه کلاسی',
    'announcements': 'اطلاعیه‌ها', 'stats': 'گزارش‌ها', 'chat': 'پیام‌ها',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(rolePermissionsProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('مدیریت سطح دسترسی')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 28), children: [
        GlassCard(padding: const EdgeInsets.all(14), child: Text('مدیر مجموعه می‌تواند دسترسی نقش‌های عادی را در این دستگاه تنظیم کند. مدیر مدرسه و مدیر مجموعه همواره به پنل مدیریتی خود دسترسی دارند. در نسخه آنلاین همین قوانین باید در API نیز اعمال شوند.', style: AppTextStyles.bodyMuted.copyWith(height: 1.7))),
        const SizedBox(height: 14),
        ...roles.entries.map((role) => Padding(padding: const EdgeInsets.only(bottom: 12), child: GlassCard(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(role.value, style: AppTextStyles.h2),
          const SizedBox(height: 8),
          ...modules.entries.map((module) => SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            activeColor: AppColors.success,
            title: Text(module.value, style: AppTextStyles.body),
            value: permissions[role.key]?.contains(module.key) ?? false,
            onChanged: (value) => ref.read(rolePermissionsProvider.notifier).setPermission(role.key, module.key, value),
          )),
        ])))),
        const SizedBox(height: 6),
        GlassButton(label: 'بازگردانی دسترسی‌های پیش‌فرض', icon: Icons.restart_alt_rounded, color1: AppColors.purple, color2: AppColors.blue, onPressed: () async { await ref.read(rolePermissionsProvider.notifier).resetDefaults(); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('دسترسی‌های پیش‌فرض بازیابی شد.'))); }),
      ]),
    );
  }
}
