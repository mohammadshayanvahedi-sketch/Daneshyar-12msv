import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../services/backup_service.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  final BackupService _backupService = BackupService();
  bool _busy = false;

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final saved = await _backupService.exportBackup();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(saved ? 'فایل پشتیبان آماده و ذخیره شد.' : 'ذخیره فایل لغو شد.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ساخت نسخه پشتیبان ناموفق بود: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('بازیابی اطلاعات'),
        content: const Text(
          'اطلاعات موجود با داده‌های داخل فایل پشتیبان هم‌پوشانی خواهند داشت. '
          'پیشنهاد می‌شود ابتدا از وضعیت فعلی نیز نسخه پشتیبان بگیرید. ادامه می‌دهید؟',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('ادامه')),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      final restored = await _backupService.restoreBackup();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(restored == 0 ? 'بازیابی لغو شد یا داده‌ای بازیابی نشد.' : '$restored مورد از اطلاعات بازیابی شد. برای اعمال همه تغییرات، برنامه را دوباره باز کنید.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('بازیابی انجام نشد: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('پشتیبان‌گیری و بازیابی')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.backup_rounded, color: AppColors.blue, size: 34),
                const SizedBox(height: 10),
                Text('نسخه پشتیبان اطلاعات محلی', style: AppTextStyles.h2),
                const SizedBox(height: 6),
                Text(
                  'از داده‌های ذخیره‌شده روی همین دستگاه یک فایل JSON تهیه می‌شود. '
                  'این فایل ممکن است شامل اطلاعات شخصی و داده‌های حساب‌های محلی باشد؛ آن را در فضای عمومی منتشر نکنید.',
                  style: AppTextStyles.bodyMuted,
                ),
                const SizedBox(height: 14),
                GlassButton(
                  label: 'ساخت و ذخیره نسخه پشتیبان',
                  icon: Icons.download_rounded,
                  onPressed: _export,
                  enabled: !_busy,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.settings_backup_restore_rounded, color: AppColors.purple, size: 34),
                const SizedBox(height: 10),
                Text('بازیابی از فایل پشتیبان', style: AppTextStyles.h2),
                const SizedBox(height: 6),
                Text(
                  'فقط فایل پشتیبان معتبر دانش‌یار پذیرفته می‌شود. مقادیر موجود در فایل روی کلیدهای متناظر دستگاه نوشته می‌شوند و سایر کلیدها حذف نمی‌شوند.',
                  style: AppTextStyles.bodyMuted,
                ),
                const SizedBox(height: 14),
                GlassButton(
                  label: 'انتخاب فایل و بازیابی',
                  icon: Icons.upload_file_rounded,
                  color1: AppColors.blue,
                  color2: AppColors.purple,
                  onPressed: _restore,
                  enabled: !_busy,
                ),
              ],
            ),
          ),
          if (_busy) ...[
            const SizedBox(height: 18),
            const Center(child: CircularProgressIndicator()),
          ],
          const SizedBox(height: 12),
          Text(
            'توجه: این قابلیت در نسخه ۱۱ پشتیبان‌گیری محلی است؛ هنوز نسخه پشتیبان خودکار روی سرور یا فضای ابری ایجاد نمی‌کند.',
            style: AppTextStyles.caption.copyWith(color: AppColors.warning),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
