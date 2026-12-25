import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';

class AcademicYearScreen extends StatefulWidget {
  const AcademicYearScreen({super.key});

  @override
  State<AcademicYearScreen> createState() => _AcademicYearScreenState();
}

class _AcademicYearScreenState extends State<AcademicYearScreen> {
  static const String _yearsKey = 'daneshyar_v10_academic_years';
  static const String _activeYearKey = 'daneshyar_v10_active_academic_year_id';

  List<Map<String, dynamic>> _years = [];
  String? _activeId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_yearsKey);
      final decoded = raw == null ? null : jsonDecode(raw);
      final loaded = decoded is List
          ? decoded.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList()
          : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        _years = loaded;
        _activeId = prefs.getString(_activeYearKey);
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('بارگذاری سال‌های تحصیلی ناموفق بود: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<bool> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setString(_yearsKey, jsonEncode(_years));
      if (!saved) throw StateError('ذخیره سال تحصیلی ناموفق بود.');
      if (_activeId == null) {
        await prefs.remove(_activeYearKey);
      } else {
        await prefs.setString(_activeYearKey, _activeId!);
      }
      if (mounted) setState(() {});
      return true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ذخیره تغییرات انجام نشد: $error')),
        );
      }
      return false;
    }
  }

  Future<void> _addOrEdit({Map<String, dynamic>? existing}) async {
    final controller = TextEditingController(
      text: (existing?['title'] ?? '').toString(),
    );
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing == null ? 'افزودن سال تحصیلی' : 'ویرایش سال تحصیلی'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textDirection: TextDirection.rtl,
          decoration: const InputDecoration(
            labelText: 'عنوان سال تحصیلی',
            hintText: 'مثلاً ۱۴۰۵-۱۴۰۶',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('ذخیره')),
        ],
      ),
    );

    final title = controller.text.trim();
    controller.dispose();
    if (accepted != true) return;
    if (title.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('عنوان سال تحصیلی را وارد کنید.')),
        );
      }
      return;
    }
    final duplicate = _years.any((year) =>
        (year['title'] ?? '').toString().trim().toLowerCase() == title.toLowerCase() &&
        (existing == null || year['id'].toString() != existing['id'].toString()));
    if (duplicate) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('این سال تحصیلی قبلاً ثبت شده است.')),
        );
      }
      return;
    }

    final previous = List<Map<String, dynamic>>.from(_years);
    if (existing == null) {
      final item = <String, dynamic>{
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'title': title,
        'createdAt': DateTime.now().toIso8601String(),
      };
      _years.insert(0, item);
      _activeId ??= item['id'] as String;
    } else {
      final index = _years.indexWhere((year) => year['id'].toString() == existing['id'].toString());
      if (index >= 0) _years[index]['title'] = title;
    }
    if (!await _persist()) {
      _years = previous;
      if (mounted) setState(() {});
    }
  }

  Future<void> _setActive(String id) async {
    final previous = _activeId;
    setState(() => _activeId = id);
    if (!await _persist()) {
      if (mounted) setState(() => _activeId = previous);
    }
  }

  Future<void> _delete(Map<String, dynamic> year) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف سال تحصیلی'),
        content: Text('سال تحصیلی «${year['title']}» حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('حذف')),
        ],
      ),
    );
    if (confirmed != true) return;
    final previous = List<Map<String, dynamic>>.from(_years);
    final previousActive = _activeId;
    _years.removeWhere((item) => item['id'].toString() == year['id'].toString());
    if (_activeId == year['id'].toString()) {
      _activeId = _years.isEmpty ? null : _years.first['id'].toString();
    }
    if (!await _persist()) {
      _years = previous;
      _activeId = previousActive;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('مدیریت سال تحصیلی')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addOrEdit,
        backgroundColor: AppColors.purple,
        foregroundColor: AppColors.bg,
        icon: const Icon(Icons.add_rounded),
        label: const Text('افزودن سال'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'سال فعال برای نمایش و ثبت اطلاعات جدید در نسخه آفلاین مشخص می‌شود. اتصال تمام سوابق قدیمی به سال تحصیلی در مرحله مهاجرت دیتابیس مرکزی انجام خواهد شد.',
                    style: AppTextStyles.bodyMuted,
                  ),
                ),
                const SizedBox(height: 12),
                if (_years.isEmpty)
                  GlassCard(
                    padding: const EdgeInsets.all(20),
                    child: Text('هنوز سال تحصیلی ثبت نشده است.', style: AppTextStyles.bodyMuted, textAlign: TextAlign.center),
                  ),
                ..._years.map((year) {
                  final id = (year['id'] ?? '').toString();
                  final active = id == _activeId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      padding: const EdgeInsets.all(14),
                      borderColor: active ? AppColors.success.withOpacity(.55) : AppColors.stroke,
                      child: Row(
                        children: [
                          Icon(active ? Icons.check_circle_rounded : Icons.calendar_month_rounded, color: active ? AppColors.success : AppColors.blue),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text((year['title'] ?? 'بدون عنوان').toString(), style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                                Text(active ? 'سال تحصیلی فعال' : 'غیرفعال', style: AppTextStyles.caption),
                              ],
                            ),
                          ),
                          if (!active) IconButton(tooltip: 'فعال‌سازی', onPressed: () => _setActive(id), icon: const Icon(Icons.check_circle_outline)),
                          IconButton(tooltip: 'ویرایش', onPressed: () => _addOrEdit(existing: year), icon: const Icon(Icons.edit_outlined)),
                          IconButton(tooltip: 'حذف', onPressed: () => _delete(year), icon: const Icon(Icons.delete_outline, color: AppColors.danger)),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 70),
              ],
            ),
    );
  }
}
