// ===== Settings screen: theme switch, background picker, animation toggle, clear data =====
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../app/providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeIndex = ref.watch(themeIndexProvider);
    final animations = ref.watch(animationsProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('تنظیمات')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          Text('ظاهر', style: AppTextStyles.h2),
          const SizedBox(height: 10),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('رنگ پس‌زمینه', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: AppColors.bgThemes.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1,
                  ),
                  itemBuilder: (context, i) {
                    final selected = themeIndex == i;
                    final colors = AppColors.bgThemes[i];
                    return GestureDetector(
                      onTap: () => ref.read(themeIndexProvider.notifier).set(i),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: colors,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? AppColors.blue : AppColors.stroke,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: selected
                            ? const Icon(Icons.check_rounded, color: Colors.white, size: 22)
                            : null,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('انیمیشن‌های تزئینی', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('نمادها و افکت‌های ورود درس‌ها', style: AppTextStyles.caption),
                    ],
                  ),
                ),
                Switch(
                  value: animations,
                  activeColor: AppColors.purple,
                  onChanged: (v) => ref.read(animationsProvider.notifier).set(v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text('موسیقی', style: AppTextStyles.h2),
          const SizedBox(height: 10),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.music_note_rounded, color: AppColors.arabic),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('انتخاب فایل موسیقی', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('از بخش موسیقی مطالعه فایل صوتی خودت را انتخاب کن', style: AppTextStyles.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text('داده‌ها', style: AppTextStyles.h2),
          const SizedBox(height: 10),
          GlassButton(
            label: 'پاک‌کردن داده‌های محلی',
            icon: Icons.delete_forever_rounded,
            color1: AppColors.danger,
            color2: AppColors.danger,
            textColor: Colors.white,
            onPressed: () async {
              final ok = await _confirmClear(context);
              if (!ok) return;
              await ref.read(storageProvider).clearAll();
              await ref.read(learningContentProvider.notifier).clearInMemory();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('داده‌های محلی پاک شد.')),
                );
              }
            },
          ),
          const SizedBox(height: 22),
          Text('درباره', style: AppTextStyles.h2),
          const SizedBox(height: 10),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppConstants.appName, style: AppTextStyles.h2),
                const SizedBox(height: 6),
                Text('سازنده: ${AppConstants.creatorName}', style: AppTextStyles.bodyMuted),
                const SizedBox(height: 4),
                Text('نسخه: ${AppConstants.version}', style: AppTextStyles.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('پاک‌کردن داده‌ها'),
        content: const Text('تمام تکالیف، برنامه‌ها، فلش‌کارت‌ها و اعلان‌های محلی پاک می‌شوند. این کار قابل بازگشت نیست.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('پاک کن', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    return ok ?? false;
  }
}
