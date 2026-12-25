import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../services/role_auth_service.dart';

class RoleLoginScreen extends ConsumerStatefulWidget {
  const RoleLoginScreen({super.key, required this.role});
  final String role;

  @override
  ConsumerState<RoleLoginScreen> createState() => _RoleLoginScreenState();
}

class _RoleLoginScreenState extends ConsumerState<RoleLoginScreen> {
  final _password = TextEditingController();
  final _auth = RoleAuthService();
  bool _obscure = true;
  String? _error;
  bool _busy = false;

  String get _roleTitle => _roleTitles[widget.role] ?? 'ورود نقش';

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    final result = await _auth.verify(widget.role, _password.text);
    if (!mounted) return;

    if (result.success) {
      ref.read(adminAuthedProvider.notifier).state = true;
      await ref.read(roleProvider.notifier).setRole(widget.role);
      if (!mounted) return;
      context.go(_isManagementRole(widget.role) ? '/admin' : '/workspace');
      return;
    }

    setState(() { _error = result.error; _busy = false; });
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
                Text('برای ورود به فضای اختصاصی، رمز این نقش را وارد کن.', style: AppTextStyles.bodyMuted, textAlign: TextAlign.center),
                const SizedBox(height: 22),
                GlassCard(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  TextField(
                    controller: _password,
                    obscureText: _obscure,
                    keyboardType: TextInputType.visiblePassword,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'رمز ورود',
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
                  TextButton.icon(
                    onPressed: _busy ? null : _openChangePassword,
                    icon: const Icon(Icons.key_rounded, size: 18),
                    label: const Text('تغییر رمز ورود این نقش'),
                  ),
                ])),
                const SizedBox(height: 14),
                Text('رمز هر نقش به‌صورت محلی و رمزنگاری‌شده (PBKDF2) ذخیره می‌شود؛ پس از چند تلاش ناموفق، ورود موقتاً قفل می‌شود. این حالت آفلاین جایگزین احراز هویت سمت سرور نیست.', style: AppTextStyles.caption.copyWith(fontSize: 11), textAlign: TextAlign.center),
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
