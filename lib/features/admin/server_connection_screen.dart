import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';

class ServerConnectionScreen extends ConsumerStatefulWidget {
  const ServerConnectionScreen({super.key});
  @override
  ConsumerState<ServerConnectionScreen> createState() => _ServerConnectionScreenState();
}

class _ServerConnectionScreenState extends ConsumerState<ServerConnectionScreen> {
  static const _key = 'daneshyar_v12_server_base_url';
  final _url = TextEditingController();
  bool _busy = false;
  String _status = 'نشانی سرور را وارد و ذخیره کنید.';
  bool? _connected;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _url.text = prefs.getString(_key) ?? '');
  }

  Future<void> _save() async {
    final value = _url.text.trim();
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasAuthority || !(uri.scheme == 'https' || uri.scheme == 'http')) {
      setState(() { _connected = false; _status = 'نشانی معتبر با http یا https وارد کنید.'; });
      return;
    }
    await (await SharedPreferences.getInstance()).setString(_key, value);
    if (mounted) setState(() => _status = 'نشانی سرور روی این دستگاه ذخیره شد.');
  }

  Future<void> _test() async {
    final value = _url.text.trim();
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasAuthority || !(uri.scheme == 'https' || uri.scheme == 'http')) {
      setState(() { _connected = false; _status = 'ابتدا نشانی معتبر سرور را وارد کنید.'; });
      return;
    }
    setState(() { _busy = true; _status = 'در حال بررسی ارتباط...'; _connected = null; });
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      setState(() {
        _connected = response.statusCode >= 200 && response.statusCode < 500;
        _status = 'پاسخ سرور: HTTP ${response.statusCode}. این فقط آزمون دسترسی شبکه است؛ همگام‌سازی داده تا زمان تعریف API رسمی فعال نیست.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _connected = false; _status = 'اتصال برقرار نشد: ${e.toString()}'; });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() { _url.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(title: const Text('اتصال به سرور')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      GlassCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.dns_rounded, color: AppColors.blue, size: 42),
        const SizedBox(height: 10),
        Text('تنظیم سرور مدرسه', style: AppTextStyles.h2, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text('نشانی اصلی سرور مدرسه یا سازمان را وارد کنید. تنظیمات فقط روی همین دستگاه ذخیره می‌شود.', style: AppTextStyles.caption),
        const SizedBox(height: 14),
        TextField(controller: _url, keyboardType: TextInputType.url, textDirection: TextDirection.ltr,
          decoration: const InputDecoration(labelText: 'نشانی سرور', hintText: 'https://school.example.ir')),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save_outlined), label: const Text('ذخیره نشانی')),
        OutlinedButton.icon(onPressed: _busy ? null : _test, icon: const Icon(Icons.wifi_tethering_rounded), label: Text(_busy ? 'در حال بررسی...' : 'آزمایش اتصال')),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(_connected == null ? Icons.info_outline : (_connected! ? Icons.check_circle_outline : Icons.error_outline),
            color: _connected == null ? AppColors.blue : (_connected! ? AppColors.success : AppColors.danger)),
          const SizedBox(width: 8),
          Expanded(child: Text(_status, style: AppTextStyles.caption)),
        ]),
      ])),
      const SizedBox(height: 12),
      GlassCard(padding: const EdgeInsets.all(14), child: Text(
        'حالت آفلاین همچنان فعال می‌ماند. برای همگام‌سازی واقعی اطلاعات معلمان، معاونان و مدیران، سرور باید API احراز هویت، دریافت و ارسال داده و سیاست دسترسی مشخص داشته باشد. این صفحه بدون قرارداد API، داده محرمانه‌ای ارسال نمی‌کند.',
        style: AppTextStyles.caption,
      )),
    ]),
  );
}
