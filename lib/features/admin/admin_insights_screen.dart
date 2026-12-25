import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../services/school_management_storage_service.dart';

class AdminInsightsScreen extends StatelessWidget {
  const AdminInsightsScreen({super.key, this.showReports = false});

  final bool showReports;
  static final SchoolManagementStorageService _storage = SchoolManagementStorageService();

  Future<Map<String, int>> _loadStats() async {
    await _storage.migrateLegacyDataIfNeeded();
    final teachers = await _storage.readTeachers();
    final attendance = await _storage.readAttendance();
    final prefs = await SharedPreferences.getInstance();
    var students = 0;
    final rawStudents = prefs.getString('v5_students');
    if (rawStudents != null && rawStudents.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawStudents);
        if (decoded is List) students = decoded.length;
      } catch (_) {
        students = 0;
      }
    }

    // v11: count the real student accounts too. v10 only looked at the
    // generic v5 module records, so real on-device student profiles were
    // never reflected in the dashboard.
    final rawProfiles = prefs.getString('student_profiles');
    if (rawProfiles != null && rawProfiles.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawProfiles);
        if (decoded is List) {
          students = students > decoded.length ? students : decoded.length;
        }
      } catch (_) {
        // Keep the v5 count if the profile store is damaged.
      }
    }

    final classes = <String>{};
    for (final teacher in teachers) {
      classes.addAll((teacher['classes'] ?? '').toString().split(',').map((value) => value.trim()).where((value) => value.isNotEmpty));
    }
    final present = attendance.where((row) => row['status'] == 'حاضر').length;
    final absent = attendance.where((row) => row['status'] == 'غایب').length;
    final late = attendance.where((row) => row['status'] == 'با تأخیر').length;
    final excused = attendance.where((row) => row['status'] == 'موجه').length;
    return {
      'teachers': teachers.length,
      'students': students,
      'classes': classes.length,
      'attendance': attendance.length,
      'present': present,
      'absent': absent,
      'late': late,
      'excused': excused,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(showReports ? 'گزارش‌های آموزشی' : 'داشبورد آماری مدیر')),
      body: FutureBuilder<Map<String, int>>(
        future: _loadStats(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('بارگذاری آمار ناموفق بود: ${snapshot.error}'));
          }
          final stats = snapshot.data ?? <String, int>{};
          final total = stats['attendance'] ?? 0;
          final present = stats['present'] ?? 0;
          final rate = total == 0 ? 0 : (present * 100 / total).round();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.insights_rounded, color: AppColors.blue, size: 34),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(showReports ? 'خلاصه گزارش حضور و غیاب' : 'نمای کلی مدرسه', style: AppTextStyles.h2),
                          Text('آمار محلی همین دستگاه • بدون اتصال به سرور', style: AppTextStyles.caption),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.55,
                children: [
                  _stat('معلمان', stats['teachers'] ?? 0, Icons.cast_for_education_rounded, AppColors.purple),
                  _stat('دانش‌آموزان', stats['students'] ?? 0, Icons.school_rounded, AppColors.blue),
                  _stat('کلاس‌ها', stats['classes'] ?? 0, Icons.meeting_room_rounded, AppColors.arabic),
                  _stat('سوابق حضور و غیاب', total, Icons.fact_check_rounded, AppColors.success),
                ],
              ),
              const SizedBox(height: 16),
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('گزارش وضعیت حضور و غیاب', style: AppTextStyles.h2),
                    const SizedBox(height: 12),
                    _statusLine('حاضر', present, AppColors.success),
                    _statusLine('غایب', stats['absent'] ?? 0, AppColors.danger),
                    _statusLine('با تأخیر', stats['late'] ?? 0, AppColors.warning),
                    _statusLine('غیبت موجه', stats['excused'] ?? 0, AppColors.blue),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('درصد حضور از کل رکوردها', style: AppTextStyles.bodyMuted),
                        Text('$rate٪', style: AppTextStyles.h2.copyWith(color: AppColors.success)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'این گزارش‌ها از اطلاعات محلی موجود محاسبه می‌شوند. آمار دانش‌آموزان فقط از فهرست محلی دانش‌آموزان خوانده می‌شود و ممکن است همه حساب‌های مستقل را پوشش ندهد.',
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _stat(String label, int value, IconData icon, Color color) {
    return GlassCard(
      padding: const EdgeInsets.all(13),
      borderColor: color.withOpacity(.24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color),
          Text('$value', style: AppTextStyles.h1.copyWith(color: color, fontSize: 24)),
          Text(label, style: AppTextStyles.caption),
        ],
      ),
    );
  }

  Widget _statusLine(String label, int value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 9),
          Expanded(child: Text(label, style: AppTextStyles.bodyMuted)),
          Text('$value', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
