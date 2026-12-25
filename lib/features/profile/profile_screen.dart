import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/constants.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../app/providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final TextEditingController _nameCtrl;
  Map<String, dynamic>? _profile;
  bool _loadingProfile = true;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: ref.read(displayNameProvider));
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final id = await ref.read(storageProvider).getActiveStudentId();
    final profiles = await ref.read(storageProvider).getStudentProfiles();
    if (!mounted) return;
    Map<String, dynamic>? found;
    for (final profile in profiles) {
      if (profile['id'] == id) { found = profile; break; }
    }
    setState(() {
      _profile = found;
      _loadingProfile = false;
    });
  }

  @override
  void dispose() { _nameCtrl.dispose(); super.dispose(); }

  Future<void> _pickPhoto() async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: false,
      );
      if (picked == null || picked.files.isEmpty || _profile == null) return;
      final sourcePath = picked.files.single.path;
      if (sourcePath == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final targetDir = Directory('${dir.path}/student_profiles');
      await targetDir.create(recursive: true);
      final previousPath = _profile!['photoPath'] as String? ?? '';
      final sourceName = picked.files.single.name;
      final extension = sourcePath.contains('.')
          ? sourcePath.substring(sourcePath.lastIndexOf('.')).toLowerCase()
          : (sourceName.contains('.') ? '.${sourceName.split('.').last.toLowerCase()}' : '.jpg');
      final target = '${targetDir.path}/${_profile!['id']}_${DateTime.now().microsecondsSinceEpoch}$extension';
      await File(sourcePath).copy(target);
      await ref.read(storageProvider).updateStudentProfile(_profile!['id'] as String, {'photoPath': target});
      if (previousPath.isNotEmpty && previousPath != target) {
        try {
          final oldFile = File(previousPath);
          if (await oldFile.exists()) await oldFile.delete();
        } catch (_) {}
      }
      await _loadProfile();
      if (mounted) {
        imageCache.clear();
        imageCache.clearLiveImages();
        setState(() {});
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ذخیره عکس انجام نشد: $e')));
    }
  }

  Future<void> _removePhoto() async {
    final path = _profile?['photoPath'] as String? ?? '';
    if (path.isNotEmpty) {
      try { final f = File(path); if (await f.exists()) await f.delete(); } catch (_) {}
    }
    if (_profile != null) {
      await ref.read(storageProvider).updateStudentProfile(_profile!['id'] as String, {'photoPath': ''});
      await _loadProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = ref.watch(displayNameProvider);
    ref.listen<String>(displayNameProvider, (previous, next) {
      if (_nameCtrl.text != next) _nameCtrl.text = next;
    });
    final role = ref.watch(roleProvider);
    final photoPath = _profile?['photoPath'] as String? ?? '';
    final hasPhoto = photoPath.isNotEmpty && File(photoPath).existsSync();
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('پروفایل'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          Center(child: Stack(alignment: Alignment.bottomLeft, children: [
            Container(
              width: 104, height: 104,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.purple, AppColors.blue]),
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: AppColors.purple.withOpacity(0.3), blurRadius: 18, offset: const Offset(0, 6))],
              ),
              child: ClipOval(child: hasPhoto
                ? Image.file(File(photoPath), key: ValueKey(photoPath), fit: BoxFit.cover, errorBuilder: (_, __, ___) => Center(child: Text(name.isNotEmpty ? name.substring(0, 1) : '؟', style: AppTextStyles.display.copyWith(fontSize: 38, color: AppColors.bg))))
                : Center(child: Text(name.isNotEmpty ? name.substring(0, 1) : '؟', style: AppTextStyles.display.copyWith(fontSize: 38, color: AppColors.bg)))),
            ),
            IconButton.filled(
              onPressed: _pickPhoto,
              icon: const Icon(Icons.photo_camera_rounded),
              style: IconButton.styleFrom(backgroundColor: AppColors.blue, foregroundColor: AppColors.bg),
            ),
          ])),
          if (hasPhoto) Align(alignment: Alignment.center, child: TextButton.icon(onPressed: _removePhoto, icon: const Icon(Icons.delete_outline), label: const Text('حذف عکس'))),
          const SizedBox(height: 12),
          Text(name, style: AppTextStyles.h1, textAlign: TextAlign.center),
          if (_profile != null) Text('@${_profile!['username']}', style: AppTextStyles.caption, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text('${AppConstants.grade} • ${AppConstants.major}', style: AppTextStyles.bodyMuted, textAlign: TextAlign.center),
          const SizedBox(height: 22),
          GlassCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('نام نمایشی', style: AppTextStyles.bodyMuted),
            const SizedBox(height: 8),
            TextField(controller: _nameCtrl, decoration: const InputDecoration(hintText: 'نام خود را وارد کن')),
            const SizedBox(height: 14),
            GlassButton(label: 'ذخیره نام', icon: Icons.check_rounded, color1: AppColors.purple, color2: AppColors.blue, onPressed: () async {
              final value = _nameCtrl.text.trim().isEmpty ? 'دانش‌آموز' : _nameCtrl.text.trim();
              await ref.read(displayNameProvider.notifier).set(value);
              if (_profile != null) await ref.read(storageProvider).updateStudentProfile(_profile!['id'] as String, {'firstName': value});
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نام ذخیره شد.')));
            }),
          ])),
          const SizedBox(height: 14),
          GlassCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ابزارهای آموزشی', style: AppTextStyles.h2),
            const SizedBox(height: 12),
            _row(Icons.grade_rounded, 'دفتر نمرات و کارنامه', AppColors.blue, () => context.push('/grades')),
            _row(Icons.event_available_rounded, 'تقویم امتحانات', AppColors.purple, () => context.push('/exam-calendar')),
            _row(Icons.auto_awesome_rounded, 'دستیار هوشمند آفلاین', AppColors.arabic, () => context.push('/study-assistant')),
            _row(Icons.people_alt_rounded, 'تغییر حساب کاربری', AppColors.blue, () => context.go('/accounts?switch=1')),
            _row(Icons.info_outline_rounded, 'درباره اپ', AppColors.blue, () => context.push('/about')),
            _row(Icons.notifications_none_rounded, 'اعلان‌ها', AppColors.purple, () => context.push('/notifications')),
            _row(Icons.settings_rounded, 'تنظیمات', AppColors.textSecondary, () => context.push('/settings')),
          ])),
          const SizedBox(height: 18),
          
GlassButton(
  label: 'خروج از حساب',
  icon: Icons.logout_rounded,
  color1: AppColors.danger,
  color2: AppColors.danger,
  textColor: Colors.white,
  onPressed: () async {
    final ok = await _confirm(context);
    if (!ok) return;

    await ref.read(activeStudentIdProvider.notifier).set(null);
    await ref.read(roleProvider.notifier).clear();

    if (mounted) {
      context.go('/role');
    }
  },
),
          if (role == 'admin') ...[
            const SizedBox(height: 12),
            GlassButton(label: 'ورود به پنل مدیریت', icon: Icons.admin_panel_settings_rounded, color1: AppColors.purpleDark, color2: AppColors.purple, onPressed: () => context.push('/admin')),
          ],
          if (_loadingProfile) const Padding(padding: EdgeInsets.all(8), child: Center(child: CircularProgressIndicator())),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String title, Color color, VoidCallback onTap) => Material(
    color: Colors.transparent,
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(12), child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [Icon(icon, color: color, size: 22), const SizedBox(width: 12), Expanded(child: Text(title, style: AppTextStyles.body)), const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted, size: 20)]),
    )),
  );

  Future<bool> _confirm(BuildContext context) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('خروج از حساب'),
      content: const Text('اطلاعات این حساب باقی می‌ماند و هر زمان می‌توانی دوباره وارد شوی.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('خروج', style: TextStyle(color: AppColors.danger))),
      ],
    ));
    return ok ?? false;
  }
}
