import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../services/audit_log_service.dart';

class AuditLogScreen extends StatelessWidget {
  const AuditLogScreen({super.key});

  static final AuditLogService _service = AuditLogService();

  String _dateLabel(String value) {
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return value;
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}  ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _actionLabel(String value) {
    switch (value) {
      case 'create': return 'ایجاد';
      case 'update': return 'ویرایش';
      case 'delete': return 'حذف';
      default: return value;
    }
  }

  String _entityLabel(String value) {
    switch (value) {
      case 'teacher': return 'معلم';
      case 'attendance': return 'حضور و غیاب';
      default: return value;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('گزارش فعالیت‌های مدیریتی')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _service.readLatest(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('بارگذاری گزارش فعالیت ناموفق بود: ${snapshot.error}'));
          }
          final entries = snapshot.data ?? [];
          if (entries.isEmpty) {
            return Center(child: Text('هنوز فعالیت مدیریتی ثبت نشده است.', style: AppTextStyles.bodyMuted));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: GlassCard(
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    children: [
                      const Icon(Icons.history_rounded, color: AppColors.blue),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${_actionLabel((entry['action'] ?? '').toString())} ${_entityLabel((entry['entity'] ?? '').toString())}', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                            Text('${entry['actorName'] ?? 'کاربر'} • ${entry['actorRole'] ?? ''}', style: AppTextStyles.caption),
                            Text(_dateLabel((entry['createdAt'] ?? '').toString()), style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
