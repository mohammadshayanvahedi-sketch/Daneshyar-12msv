import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../services/role_auth_service.dart';
import '../../services/offline_school_directory.dart';

class RoleLoginScreen extends ConsumerStatefulWidget {
  const RoleLoginScreen({super.key, required this.role});
  final String role;

  @override
  ConsumerState<RoleLoginScreen> createState() => _RoleLoginScreenState();
}

class _RoleLoginScreenState extends ConsumerState<RoleLoginScreen> {
  final _password = TextEditingController();
  final _username = TextEditingController();
  final _schoolName = TextEditingController();
  final _directory = OfflineSchoolDirectory();
  bool get _usesPersonnelCode => widget.role == 'school_manager' || widget.role == 'organization_manager';
  final _auth = RoleAuthService();
  bool _obscure = true;
  String? _error;
  bool _busy = false;

  String get _roleTitle => _roleTitles[widget.role] ?? 'ورود نقش';

  @override
  void dispose() {
    _password.dispose();
    _username.dispose();
    _schoolName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    final account = _usesPersonnelCode
        ? await _directory.authenticate(widget.role, _username.text, _password.text, schoolName: _schoolName.text)
        : null;
    final result = _usesPersonnelCode
        ? RoleAuthResult(success: account != null, error: 'نام کاربری یا کد پرسنلی معتبر نیست.')
        : await _auth.verify(widget.role, _password.text);
    if (!mounted) return;

    if (result.success) {
      if (account != null) {
        await ref.read(displayNameProvider.notifier).set(account['name'].toString());
        final prefs = await SharedPreferences.getInstance();
        final schoolId = account['schoolId']?.toString() ?? '';
        if (schoolId.isEmpty) {
          await prefs.remove('daneshyar_vip12_active_school_id');
        } else {
          await prefs.setString('daneshyar_vip12_active_school_id', schoolId);
        }
      }
      ref.read(adminAuthedProvider.notifier).state = true;
      await ref.read(roleProvider.notifier).setRole(widget.role);
      if (!mounted) return;
      context.go(_isManagementRole(widget.role) ? '/admin' : '/workspace');
      return;
    }

    setState(() { _error = result.error; _busy = false; });
  }

  Future<void> _setupOrganizationManager() async {
    final name = TextEditingController();
    final username = TextEditingController();
    final code = TextEditingController();
    String? error;
    await showDialog<void>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
      backgroundColor: AppColors.panel,
      title: const Text('راه‌اندازی مدیر مجموعه'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'نام مدیر مجموعه')),
        TextField(controller: username, decoration: const InputDecoration(labelText: 'نام کاربری')),
        TextField(controller: code, obscureText: true, decoration: const InputDecoration(labelText: 'کد پرسنلی اختصاصی (حداقل ۶ رقم)')),
        if (error != null) Text(error!, style: const TextStyle(color: AppColors.danger)),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')), FilledButton(onPressed: () async {
        try {
          await _directory.createOrganizationManager(username: username.text, fullName: name.text, code: code.text);
          if (ctx.mounted) Navigator.pop(ctx);
          if (mounted) setState(() => _error = 'حساب مدیر مجموعه ساخته شد؛ اکنون با نام کاربری و کد پرسنلی وارد شو.');
        } catch (e) { setDialog(() => error = e.toString().replaceFirst('Bad state: ', '')); }
      }, child: const Text('ساخت حساب'))],
    )));
    name.dispose(); username.dispose(); code.dispose();
  }

  Future<void> _openChangePassword() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final repeatCtrl = TextEditingController();
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: AppColors.panel,
          title: const Text('تغییر رمز ورود نقش'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'رمز فعلی',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: newCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'رمز جدید (حداقل ۶ کاراکتر)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: repeatCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'تکرار رمز جدید',
                  ),
                ),
                if (dialogError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    dialogError!,
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.danger),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () async {
                setDialogState(() => dialogError = null);
                if (newCtrl.text.trim() != repeatCtrl.text.trim()) {
                  setDialogState(() =>
                      dialogError = 'رمز جدید و تکرار آن یکسان نیستند.');
                  return;
                }
                final result = await _auth.changePassword(
                  widget.role,
                  currentCtrl.text,
                  newCtrl.text,
                );
                if (!dialogContext.mounted) return;
                if (result.success) {
                  Navigator.of(dialogContext).pop();
                  if (mounted) {
                    setState(() => _error =
                        'رمز ورود این نقش با موفقیت تغییر کرد. با رمز جدید وارد شوید.');
                  }
                } else {
                  setDialogState(() => dialogError = result.error);
                }
              },
              child: const Text('تغییر رمز'),
            ),
          ],
        ),
      ),
    );

    currentCtrl.dispose();
    newCtrl.dispose();
    repeatCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ref.watch(bgGradientProvider);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors)),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Icon(Icons.admin_panel_settings_rounded, size: 64, color: AppColors.purple),
                const SizedBox(height: 18),
                Text(_roleTitle, style: AppTextStyles.h1, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(_usesPersonnelCode ? 'با نام کاربری و کد پرسنلی اختصاصی وارد شو.' : 'برای ورود به فضای اختصاصی، رمز این نقش را وارد کن.', style: AppTextStyles.bodyMuted, textAlign: TextAlign.center),
                const SizedBox(height: 22),
                GlassCard(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (_usesPersonnelCode) ...[
                    TextField(controller: _username, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'نام کاربری', prefixIcon: Icon(Icons.person_outline_rounded))),
                    if (widget.role == 'school_manager') ...[
                      const SizedBox(height: 10),
                      TextField(controller: _schoolName, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'نام مدرسه', prefixIcon: Icon(Icons.school_outlined))),
                    ],
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: _password,
                    obscureText: _obscure,
                    keyboardType: TextInputType.visiblePassword,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: _usesPersonnelCode ? 'کد پرسنلی' : 'رمز ورود',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _obscure = !_obscure)),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: AppTextStyles.caption.copyWith(color: AppColors.danger)),
                  ],
                  const SizedBox(height: 16),
                  GlassButton(label: _busy ? 'در حال بررسی...' : 'ورود', icon: Icons.login_rounded, onPressed: _submit, enabled: !_busy),
                  const SizedBox(height: 8),
                  if (!_usesPersonnelCode) TextButton.icon(
                    onPressed: _busy ? null : _openChangePassword,
                    icon: const Icon(Icons.key_rounded, size: 18),
                    label: const Text('تغییر رمز ورود این نقش'),
                  ),
                ])),
                const SizedBox(height: 14),
                if (_usesPersonnelCode && widget.role == 'organization_manager') TextButton.icon(onPressed: _busy ? null : _setupOrganizationManager, icon: const Icon(Icons.person_add_alt_1_rounded), label: const Text('ساخت حساب مدیر مجموعه برای اولین‌بار')),
                Text(_usesPersonnelCode ? 'کدها به نام کاربری مشخص متصل‌اند و فقط در همین دستگاه معتبرند.' : 'اطلاعات ورود به‌صورت محلی و رمزنگاری‌شده ذخیره می‌شود.', style: AppTextStyles.caption.copyWith(fontSize: 11), textAlign: TextAlign.center),
                TextButton.icon(onPressed: () async { await ref.read(roleProvider.notifier).clear(); ref.read(adminAuthedProvider.notifier).state = false; if (context.mounted) context.go('/role'); }, icon: const Icon(Icons.arrow_back_rounded), label: const Text('بازگشت')),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

bool _isManagementRole(String role) => role == 'school_manager' || role == 'organization_manager';

const _roleTitles = <String, String>{
  'teacher': 'ورود معلم',
  'deputy': 'ورود معاون',
  'parent': 'ورود والدین',
  'school_manager': 'ورود مدیر مدرسه',
  'organization_manager': 'ورود مدیر مجموعه',
};
