// ===== Notifications screen: local sample notifications with read/unread =====
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/persian_date.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/state_widgets.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../data/models/app_notification.dart';
import '../../app/providers.dart';
import '../../services/storage_service.dart';

final notificationsProvider = StateNotifierProvider<NotificationsNotifier, AsyncValue<List<AppNotification>>>((ref) {
  ref.watch(activeStudentIdProvider);
  return NotificationsNotifier(ref.watch(storageProvider));
});

class NotificationsNotifier extends StateNotifier<AsyncValue<List<AppNotification>>> {
  NotificationsNotifier(this._storage) : super(const AsyncValue.loading()) {
    _load();
  }
  final StorageService _storage;

  Future<void> _load() async {
    final stored = await _storage.getNotifications();
    final list = stored.isEmpty ? _seedSample() : stored;
    if (!mounted) return;
    state = AsyncValue.data(list);
  }

  Future<void> markRead(String id) async {
    final current = state.value ?? [];
    final next = current.map((n) => n.id == id ? n.copyWith(read: true) : n).toList();
    state = AsyncValue.data(next);
    await _storage.saveNotifications(next);
  }

  Future<void> markAllRead() async {
    final current = state.value ?? [];
    final next = current.map((n) => n.copyWith(read: true)).toList();
    state = AsyncValue.data(next);
    await _storage.saveNotifications(next);
  }

  List<AppNotification> _seedSample() {
    final now = DateTime.now();
    return [
      AppNotification(
        id: 'n1',
        title: 'خوش آمدی به دانش‌یار',
        body: 'برای شروع، به بخش دروس برو و یک درس انتخاب کن.',
        timestamp: now.subtract(const Duration(hours: 2)),
      ),
      AppNotification(
        id: 'n2',
        title: 'برنامه امروز',
        body: 'مرور فصل ۱ زیست‌شناسی در برنامه‌ریز ثبت شده.',
        timestamp: now.subtract(const Duration(minutes: 30)),
      ),
      AppNotification(
        id: 'n3',
        title: 'آزمون نمونه فعال شد',
        body: 'آزمون نمایشی ریاضی و فیزیک آماده است.',
        timestamp: now.subtract(const Duration(minutes: 5)),
        read: true,
      ),
    ];
  }
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notificationsProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('اعلان‌ها'),
        actions: [
          IconButton(
            tooltip: 'همه خوانده شد',
            icon: const Icon(Icons.done_all_rounded, color: AppColors.blue),
            onPressed: () => ref.read(notificationsProvider.notifier).markAllRead(),
          ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(message: e.toString()),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'اعلانی نیست',
              message: 'اعلان‌های نمونه و اینترنتی در بروزرسانی بعدی.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final n = list[i];
              return _tile(context, ref, n);
            },
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, WidgetRef ref, AppNotification n) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        onTap: n.read ? null : () => ref.read(notificationsProvider.notifier).markRead(n.id),
        padding: const EdgeInsets.all(14),
        borderColor: n.read ? AppColors.stroke : AppColors.purple.withOpacity(0.40),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 10, height: 10,
              margin: const EdgeInsets.only(top: 6),
              decoration: BoxDecoration(
                color: n.read ? AppColors.textMuted : AppColors.purple,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(n.title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700))),
                      if (n.isSample)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.textMuted.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('نمونه', style: AppTextStyles.caption.copyWith(fontSize: 9)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(n.body, style: AppTextStyles.bodyMuted),
                  const SizedBox(height: 6),
                  Text(
                    PersianDate.clock(n.timestamp) + ' • ' + PersianDate.toPersianDigits('${n.timestamp.year}/${n.timestamp.month.toString().padLeft(2, '0')}/${n.timestamp.day.toString().padLeft(2, '0')}'),
                    style: AppTextStyles.caption.copyWith(fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
