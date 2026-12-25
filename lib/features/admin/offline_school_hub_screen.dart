import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_button.dart';
import '../../services/offline_school_directory.dart';

class OfflineSchoolHubScreen extends StatefulWidget {
  const OfflineSchoolHubScreen({super.key});
  @override
  State<OfflineSchoolHubScreen> createState() => _OfflineSchoolHubScreenState();
}
class _OfflineSchoolHubScreenState extends State<OfflineSchoolHubScreen> {
  final _directory = OfflineSchoolDirectory();
  final _school = TextEditingController();
  final _manager = TextEditingController();
  final _username = TextEditingController();
  final _welcome = TextEditingController();
  final _motivation = TextEditingController();
  List<Map<String, dynamic>> _schools = [];
  bool _loading = true;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final rows = await _directory.schools();
    final messages = await _directory.studentMessages();
    if (!mounted) return;
    setState(() { _schools = rows; _welcome.text = messages['welcome']!; _motivation.text = messages['motivation']!; _loading = false; });
  }
  @override
  void dispose() { _school.dispose(); _manager.dispose(); _username.dispose(); _welcome.dispose(); _motivation.dispose(); super.dispose(); }
  Future<void> _createSchool() async {
    try {
      final code = await _directory.createSchool(schoolName: _school.text, managerName: _manager.text, username: _username.text);
      _school.clear(); _manager.clear(); _username.clear();
      await _load();
      if (mounted) await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.panel,
        title: const Text('کد پرسنلی صادر شد'),
        content: SelectableText('کد یک‌بار نمایش داده می‌شود. آن را در اختیار مدیر مدرسه قرار بده:\n\n$code', textAlign: TextAlign.center, style: AppTextStyles.h2.copyWith(color: AppColors.blue, letterSpacing: 2)),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('متوجه شدم'))],
      ));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', '')))); }
  }
  Future<void> _saveMessages() async {
    await _directory.saveStudentMessages(welcome: _welcome.text, motivation: _motivation.text);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('پیام‌های دانش‌آموزان ذخیره شد.')));
  }
  Widget _field(TextEditingController c, String label, {bool secret = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(controller: c, obscureText: secret, decoration: InputDecoration(labelText: label, filled: true, fillColor: AppColors.bgAlt.withOpacity(.55))),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('مدارس و پیام‌های دانش‌یار')),
    body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.all(16), children: [
      GlassCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('ساخت مدرسه و صدور کد مدیر', style: AppTextStyles.h2),
        const SizedBox(height: 6),
        Text('هر کد به نام کاربری همان مدیر متصل است و فقط در همین دستگاه کار می‌کند.', style: AppTextStyles.caption),
        const SizedBox(height: 14),
        _field(_school, 'نام مدرسه'), _field(_manager, 'نام و نام خانوادگی مدیر مدرسه'),
        _field(_username, 'نام کاربری اختصاصی مدیر'),
        Text('کد پرسنلی ۸ رقمی به‌صورت خودکار صادر می‌شود و به همین نام کاربری متصل خواهد بود.', style: AppTextStyles.caption),
        const SizedBox(height: 8),
        GlassButton(label: 'ساخت مدرسه و ثبت مدیر', icon: Icons.add_business_rounded, onPressed: _createSchool),
      ])),
      const SizedBox(height: 14),
      Text('مدارس ثبت‌شده روی این دستگاه', style: AppTextStyles.h2),
      const SizedBox(height: 8),
      if (_schools.isEmpty) const Text('هنوز مدرسه‌ای ساخته نشده است.', style: AppTextStyles.bodyMuted),
      ..._schools.map((s) => Padding(padding: const EdgeInsets.only(bottom: 8), child: GlassCard(padding: const EdgeInsets.all(13), child: Row(children: [
        const Icon(Icons.school_rounded, color: AppColors.blue),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s['name'].toString(), style: AppTextStyles.body),
          Text('مدیر: ${s['managerName']} • شناسه ورود: ${s['username']}', style: AppTextStyles.caption),
        ])),
      ])))),
      const SizedBox(height: 16),
      GlassCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('پیام‌های صفحه دانش‌آموز', style: AppTextStyles.h2),
        const SizedBox(height: 10),
        _field(_welcome, 'متن خوش‌آمدگویی'),
        _field(_motivation, 'جمله انگیزشی'),
        GlassButton(label: 'ذخیره پیام‌ها', icon: Icons.save_rounded, onPressed: _saveMessages),
      ])),
    ]),
  );
}
