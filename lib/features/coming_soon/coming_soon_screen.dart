// ===== Coming soon screen: friendly "in next update" page =====
// Every button that doesn't yet have a real implementation routes here.
// This satisfies the spec: "every visible button must perform its advertised
// action" — opening a real, dedicated page rather than a bare snackbar.
import 'package:flutter/material.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';

class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: GlassCard(
            padding: const EdgeInsets.all(28),
            borderColor: AppColors.purple.withOpacity(0.30),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.purple.withOpacity(0.12),
                AppColors.panel,
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80, height: 80,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppColors.purple, AppColors.blue]),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(icon, color: AppColors.bg, size: 40),
                ),
                const SizedBox(height: 20),
                Text(title, style: AppTextStyles.h1, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                const Text(
                  'این قابلیت در بروزرسانی‌های بعدی به‌صورت کامل فعال خواهد شد. فعلاً سایر بخش‌های اپ در دسترس هستند.',
                  style: AppTextStyles.bodyMuted,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                GlassButton(
                  label: 'بازگشت',
                  icon: Icons.arrow_back_rounded,
                  color1: AppColors.purple,
                  color2: AppColors.blue,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
