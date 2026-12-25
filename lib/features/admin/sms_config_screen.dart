// ===== SMS configuration (VIP 12) =====
// Provider settings for parent absence notifications. Without real credentials
// the integration is clearly marked "awaiting external credentials" and no
// message is ever faked as sent.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../data/models/sms.dart';

class SmsConfigScreen extends ConsumerStatefulWidget {
  const SmsConfigScreen({super.key});
  @override
  ConsumerState<SmsConfigScreen> createState() => _SmsConfigScreenState();
}

class _SmsConfigScreenState extends ConsumerState<SmsConfigScreen> {
  late TextEditingController _apiKey;
  late TextEditingController _senderLine;
  late TextEditingController _template;
  late bool _enabled;
  late bool _phoneValidation;
  late String _provider;

  @override
  void initState() {
    super.initState();
    final config = ref.read(smsConfigProvider);
    _apiKey = TextEditingController(text: config.apiKey);
    _senderLine = TextEditingController(text: config.senderLine);
    _template = TextEditingController(text: config.template);
    _enabled = config.enabled;
    _phoneValidation = config.phoneValidation;
    _provider = config.provider;
  }

  @override
  void dispose() {
    _apiKey.dispose();
    _senderLine.dispose();
    _template.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final config = SmsConfig(
      enabled: _enabled,
      provider: _provider,
      apiKey: _apiKey.text.trim(),
      senderLine: _senderLine.text.trim(),
      template: _template.text.trim().isEmpty ? 'دانش‌آموز {student} در درس {subject} مورخ {date} غایب بوده است.' : _template.text.trim(),
      phoneValidation: _phoneValidation,
    );
    await ref.read(smsConfigProvider.notifier).save(config);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تنظیمات پیامک ذخیره شد.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(smsConfigProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('تنظیمات پیامک')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(16),
            borderColor: config.hasCredentials ? AppColors.success.withOpacity(0.4) : AppColors.warning.withOpacity(0.4),
            child: Row(
              children: [
                Icon(
                  config.hasCredentials ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                  color: config.hasCredentials ? AppColors.success : AppColors.warning,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    config.hasCredentials
                        ? 'اعتبارنامه پیامک تنظیم شده است.'
                        : 'در انتظار اعتبارنامه خارجی — بدون آن پیامکی ارسال نمی‌شود.',
                    style: AppTextStyles.bodyMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('پیکربندی سرویس‌دهنده', style: AppTextStyles.h2),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _provider,
                  decoration: const InputDecoration(labelText: 'سرویس‌دهنده'),
                  items: const [
                    DropdownMenuItem(value: 'kavenegar', child: Text('کاوه‌نگار')),
                    DropdownMenuItem(value: 'smsir', child: Text('پیامک ایران')),
                  ],
                  onChanged: (v) => setState(() => _provider = v ?? _provider),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _apiKey,
                  decoration: const InputDecoration(labelText: 'کلید API'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _senderLine,
                  decoration: const InputDecoration(labelText: 'شماره ارسال‌کننده'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _template,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'قالب پیامک',
                    helperText: 'متغیرها: {student} {subject} {date} {class}',
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('فعال‌سازی ارسال پیامک'),
                  value: _enabled,
                  onChanged: (v) => setState(() => _enabled = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('اعتبارسنجی شماره تلفن والد'),
                  value: _phoneValidation,
                  onChanged: (v) => setState(() => _phoneValidation = v),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _save,
                    style: FilledButton.styleFrom(backgroundColor: AppColors.purple),
                    icon: const Icon(Icons.save_rounded),
                    label: const Text('ذخیره تنظیمات'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'نکته: پیامک فقط برای غیبت‌های تأییدشده توسط معاون ارسال می‌شود. در نبود اعتبارنامه، وضعیت پیامک به‌صورت «در انتظار اعتبارنامه» ثبت می‌شود و هرگز ارسال جعلی نمایش داده نمی‌شود.',
            style: AppTextStyles.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
