// ===== Flashcards screen: tap to flip card, browse by subject =====
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/state_widgets.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../data/models/flashcard.dart';
import '../../data/models/subject.dart';
import '../../data/seed/seed_data.dart';
import '../../app/providers.dart';
import '../../services/storage_service.dart';

final flashcardsProvider = StateNotifierProvider<FlashcardsNotifier, AsyncValue<List<Flashcard>>>((ref) {
  ref.watch(activeStudentIdProvider);
  return FlashcardsNotifier(ref.watch(storageProvider));
});

class FlashcardsNotifier extends StateNotifier<AsyncValue<List<Flashcard>>> {
  FlashcardsNotifier(this._storage) : super(const AsyncValue.loading()) {
    _load();
  }
  final StorageService _storage;

  Future<void> _load() async {
    try {
      final stored = await _storage.getFlashcards();
      final cards = stored.isEmpty ? _seedSample() : stored;
      if (!mounted) return;
      state = AsyncValue.data(cards);
    } catch (error, stackTrace) {
      if (!mounted) return;
      state = AsyncValue.error(error, stackTrace);
    }
  }

  Future<void> add(Flashcard card) async {
    final current = state.value ?? const <Flashcard>[];
    final next = [...current, card];

    // Persist first so the UI never reports a card as saved when storage failed.
    await _storage.saveFlashcards(next);
    if (!mounted) return;
    state = AsyncValue.data(next);
  }

  List<Flashcard> _seedSample() {
    return [
      const Flashcard(id: 'f1', subjectId: 'math', front: 'فرمول مجموع دنباله حسابی', back: 'Sn = n/2 × (a1 + an)'),
      const Flashcard(id: 'f2', subjectId: 'physics', front: 'یکای سرعت در SI', back: 'متر بر ثانیه (m/s)'),
      const Flashcard(id: 'f3', subjectId: 'chemistry', front: 'نشانه شیمیایی آب', back: 'H₂O'),
      const Flashcard(id: 'f4', subjectId: 'biology', front: 'واحد ساختاری بدن', back: 'سلول'),
    ];
  }
}

class FlashcardsScreen extends ConsumerStatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  ConsumerState<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends ConsumerState<FlashcardsScreen> {
  String? _filterSubject;
  int _index = 0;
  bool _showBack = false;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(flashcardsProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('فلش‌کارت'),
        automaticallyImplyLeading: false,
      ),
      body: async.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(message: e.toString()),
        data: (cards) {
          if (cards.isEmpty) {
            return const EmptyState(
              icon: Icons.flip_rounded,
              title: 'فلش‌کارتی نیست',
              message: 'با دکمه پایین یک کارت بساز.',
            );
          }
          final filtered = _filterSubject == null
              ? cards
              : cards.where((c) => c.subjectId == _filterSubject).toList();
          if (filtered.isEmpty) {
            return const EmptyState(
              icon: Icons.flip_rounded,
              title: 'کارتی برای این درس نیست',
              message: 'فیلتر دیگری را انتخاب کن یا کارت اضافه کن.',
            );
          }
          final idx = _index.clamp(0, filtered.length - 1);
          final card = filtered[idx];
          final subject = _findSubject(card.subjectId);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _chip('همه', _filterSubject == null, AppColors.purple, () {
                        setState(() {
                          _filterSubject = null;
                          _index = 0;
                        });
                      }),
                      const SizedBox(width: 8),
                      ...SeedData.subjects().map((s) => Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: _chip(s.title, _filterSubject == s.id, s.color, () {
                              setState(() {
                                _filterSubject = s.id;
                                _index = 0;
                              });
                            }),
                          )),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: GestureDetector(
                    onTap: () => setState(() => _showBack = !_showBack),
                    child: GlassCard(
                      padding: const EdgeInsets.all(28),
                      borderColor: subject.color.withOpacity(0.30),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          subject.color.withOpacity(0.18),
                          AppColors.panel,
                        ],
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            top: 0, left: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: subject.color.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(subject.title, style: AppTextStyles.caption.copyWith(color: subject.color)),
                            ),
                          ),
                          Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _showBack ? 'پاسخ' : 'سؤال',
                                  style: AppTextStyles.caption.copyWith(color: subject.color),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  _showBack ? card.back : card.front,
                                  style: AppTextStyles.h1,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  _showBack ? 'برای برگشت بزن' : 'برای دیدن پاسخ بزن',
                                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: idx > 0
                          ? () => setState(() {
                                _index = idx - 1;
                                _showBack = false;
                              })
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded, color: AppColors.blue, size: 32),
                    ),
                    Expanded(
                      child: Text(
                        'کارت ${idx + 1} از ${filtered.length}',
                        style: AppTextStyles.caption,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    IconButton(
                      onPressed: idx < filtered.length - 1
                          ? () => setState(() {
                                _index = idx + 1;
                                _showBack = false;
                              })
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded, color: AppColors.blue, size: 32),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                child: GlassButton(
                  label: 'افزودن فلش‌کارت (نمونه)',
                  icon: Icons.add_rounded,
                  color1: AppColors.purple,
                  color2: AppColors.blue,
                  onPressed: () => _showAddSheet(context, ref),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _chip(String label, bool selected, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.20) : AppColors.panel,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? color : AppColors.stroke),
        ),
        child: Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: selected ? color : AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Subject _findSubject(String id) {
    return SeedData.subjects().firstWhere(
      (s) => s.id == id,
      orElse: () => SeedData.subjects().first,
    );
  }

  void _showAddSheet(BuildContext context, WidgetRef ref) {
    final titleCtrl = TextEditingController();
    final answerCtrl = TextEditingController();
    Subject? subject = SeedData.subjects().first;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setS) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20, 16, 20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('فلش‌کارت جدید', style: AppTextStyles.h1, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(hintText: 'سؤال'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: answerCtrl,
                    decoration: const InputDecoration(hintText: 'پاسخ'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<Subject>(
                    value: subject,
                    decoration: const InputDecoration(hintText: 'درس'),
                    items: SeedData.subjects()
                        .map((s) => DropdownMenuItem(
                              value: s,
                              child: Row(
                                children: [
                                  Icon(s.icon, color: s.color, size: 20),
                                  const SizedBox(width: 8),
                                  Text(s.title),
                                ],
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setS(() => subject = v),
                  ),
                  const SizedBox(height: 16),
                  GlassButton(
                    label: 'افزودن',
                    icon: Icons.check_rounded,
                    onPressed: () async {
                      if (titleCtrl.text.trim().isEmpty ||
                          answerCtrl.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('سؤال و پاسخ را پر کن.')),
                        );
                        return;
                      }
                      final card = Flashcard(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        subjectId: subject!.id,
                        front: titleCtrl.text.trim(),
                        back: answerCtrl.text.trim(),
                      );
                      try {
                        await ref.read(flashcardsProvider.notifier).add(card);
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (error) {
                        if (!ctx.mounted) return;
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text('ذخیره فلش‌کارت انجام نشد: $error'),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
