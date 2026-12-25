import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../data/models/deputy.dart';

class DeputyManagementScreen extends ConsumerWidget {
  const DeputyManagementScreen({super.key});

  static const _permissionLabels = <String, String>{
    'attendance': 'تأیید و مدیریت حضور و غیاب',
    'students': 'مشاهده و مدیریت دانش‌آموزان',
    'teachers': 'مشاهده پرونده معلمان',
    'classes': 'مدیریت کلاس‌ها',
    'stats': 'گزارش‌های آموزشی',
    'announcements': 'اطلاعیه‌ها',
    'timetable': 'برنامه کلاسی',
  };

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final code = TextEditingController();
    final first = TextEditingController();
    final last = TextEditingController();
    final phone = TextEditingController();
    final classes = TextEditingController();
    final permissions = <String>{'attendance'};
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          backgroundColor: AppColors.panel,
          title: const Text('صدور حساب معاون'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: first, decoration: const InputDecoration(labelText: 'نام *')),
                  TextField(controller: last, decoration: const InputDecoration(labelText: 'نام خانوادگی *')),
                  TextField(controller: code, decoration: const InputDecoration(labelText: 'کد پرسنلی اختصاصی *')),
                  TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'شماره تماس (اختیاری)')),
                  TextField(controller: classes, decoration: const InputDecoration(labelText: 'کلاس‌های تحت پوشش (با ویرگول جدا شود)')),
                  const SizedBox(height: 12),
                  const Align(alignment: Alignment.centerRight, child: Text('اختیارات معاون')),
                  ..._permissionLabels.entries.map((entry) => CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(entry.value, style: AppTextStyles.caption),
                    value: permissions.contains(entry.key),
                    onChanged: (value) => setDialog(() {
                      if (value == true) {
                        permissions.add(entry.key);
                      } else {
                        permissions.remove(entry.key);
                      }
                    }),
                  )),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('صدور کد پرسنلی')),
          ],
        ),
      ),
    );
    if (ok == true) {
      try {
        await ref.read(deputiesProvider.notifier).createInvite(
          personnelCode: code.text,
          firstName: first.text,
          lastName: last.text,
          phone: phone.text,
          classes: classes.text.split(',').map((v) => v.trim()).where((v) => v.isNotEmpty).toList(),
          permissions: permissions.toList(),
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('کد پرسنلی معاون صادر شد؛ آن را فقط به همان شخص تحویل دهید.')),
          );
        }
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', ''))),
          );
        }
      }
    }
    code.dispose();
    first.dispose();
    last.dispose();
    phone.dispose();
    classes.dispose();
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, DeputyAccount deputy) async {
    final classes = TextEditingController(text: deputy.classes.join(', '));
    final permissions = {...deputy.permissions};
    var active = deputy.status != 'غیرفعال';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          backgroundColor: AppColors.panel,
          title: Text('پرونده ${deputy.fullName}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: classes, decoration: const InputDecoration(labelText: 'کلاس‌های تحت پوشش')),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('حساب فعال باشد'),
                  value: active,
                  onChanged: (v) => setDialog(() => active = v),
                ),
                ..._permissionLabels.entries.map((entry) => CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.value, style: AppTextStyles.caption),
                  value: permissions.contains(entry.key),
                  onChanged: (value) => setDialog(() {
                    if (value == true) {
                      permissions.add(entry.key);
                    } else {
                      permissions.remove(entry.key);
                    }
                  }),
                )),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره تغییرات')),
          ],
        ),
      ),
    );
    if (ok == true) {
      try {
        await ref.read(deputiesProvider.notifier).update(deputy.copyWith(
          classes: classes.text.split(',').map((v) => v.trim()).where((v) => v.isNotEmpty).toList(),
          permissions: permissions.toList(),
          status: active
              ? (deputy.username.trim().isEmpty ? 'در انتظار ثبت‌نام' : 'فعال')
              : 'غیرفعال',
        ));
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
        }
      }
    }
    classes.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deputies = ref.watch(deputiesProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('مدیریت معاونان')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _create(context, ref),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('افزودن معاون'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              const Icon(Icons.supervisor_account_rounded, color: AppColors.warning, size: 28),
              const SizedBox(width: 10),
              Expanded(child: Text(
                'پرونده معاونان مستقل از پرونده معلمان نگهداری می‌شود. هر معاون کد پرسنلی و نام کاربری خودش را دارد.',
                style: AppTextStyles.bodyMuted,
              )),
              Text('${deputies.length}', style: AppTextStyles.h2),
            ]),
          ),
          const SizedBox(height: 12),
          if (deputies.isEmpty)
            const GlassCard(
              padding: EdgeInsets.all(20),
              child: Text('هنوز حسابی برای معاونان صادر نشده است.', textAlign: TextAlign.center),
            ),
          ...deputies.map((deputy) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const CircleAvatar(
                      backgroundColor: Color(0x22FFC66D),
                      child: Icon(Icons.badge_rounded, color: AppColors.warning),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(deputy.fullName, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                        Text('کد: ${deputy.personnelCode} • ${deputy.status}', style: AppTextStyles.caption),
                      ],
                    )),
                    IconButton(
                      tooltip: 'ویرایش اختیارات',
                      onPressed: () => _edit(context, ref, deputy),
                      icon: const Icon(Icons.tune_rounded),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Text('نام کاربری: ${deputy.username.isEmpty ? 'در انتظار ثبت‌نام' : deputy.username}', style: AppTextStyles.caption),
                  Text('کلاس‌ها: ${deputy.classes.isEmpty ? 'تعیین نشده' : deputy.classes.join('، ')}', style: AppTextStyles.caption),
                  Text('اختیارات: ${deputy.permissions.map((p) => _permissionLabels[p] ?? p).join('، ')}', style: AppTextStyles.caption),
                ],
              ),
            ),
          )),
        ],
      ),
    );
  }
}
