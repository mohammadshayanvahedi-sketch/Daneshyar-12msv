// ===== Offline AI educational assistant (VIP 12) =====
// Search + ask over the local knowledge base. Works fully offline. Answers
// are always source-grounded; when nothing matches, it says so honestly.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../services/search_engine.dart';

class OfflineAssistantScreen extends ConsumerStatefulWidget {
  const OfflineAssistantScreen({super.key});
  @override
  ConsumerState<OfflineAssistantScreen> createState() => _OfflineAssistantScreenState();
}

class _OfflineAssistantScreenState extends ConsumerState<OfflineAssistantScreen> {
  final TextEditingController _query = TextEditingController();
  List<SearchResult> _results = [];
  bool _loading = false;
  String? _answer;
  String? _limitation;
  bool _searched = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    final q = _query.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _loading = true;
      _answer = null;
      _limitation = null;
      _searched = true;
    });
    final service = ref.read(offlineAiProvider);
    final results = await service.search(q, limit: 40);
    if (!mounted) return;
    setState(() {
      _results = results;
      _loading = false;
    });
  }

  Future<void> _ask() async {
    final q = _query.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _loading = true;
      _answer = null;
      _limitation = null;
    });
    final service = ref.read(offlineAiProvider);
    final answer = await service.ask(q);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _answer = answer.hasSource ? answer.explanation : null;
      _limitation = answer.limitation;
      _results = answer.results;
      _searched = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('دستیار آموزشی آفلاین')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
            child: GlassCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    controller: _query,
                    onSubmitted: (_) => _runSearch(),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'جستجو: مثلاً «یون» یا «میتوز»...',
                      prefixIcon: const Icon(Icons.search_rounded, color: AppColors.purple),
                      suffixIcon: IconButton(
                        onPressed: _query.text.isEmpty ? null : () {
                          _query.clear();
                          setState(() {
                            _results = [];
                            _answer = null;
                            _limitation = null;
                            _searched = false;
                          });
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _actionButton(
                          label: 'جستجو',
                          icon: Icons.search_rounded,
                          color: AppColors.blue,
                          onTap: _runSearch,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _actionButton(
                          label: 'پرسش از دستیار',
                          icon: Icons.auto_awesome_rounded,
                          color: AppColors.purple,
                          onTap: _ask,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_loading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (!_searched)
            Expanded(child: _welcome())
          else if (_limitation != null)
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    borderColor: AppColors.warning.withOpacity(0.3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline_rounded, color: AppColors.warning),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(_limitation!, style: AppTextStyles.bodyMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                children: [
                  if (_answer != null) ...[
                    GlassCard(
                      padding: const EdgeInsets.all(16),
                      borderColor: AppColors.purple.withOpacity(0.3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.auto_awesome_rounded, color: AppColors.purple, size: 20),
                              const SizedBox(width: 8),
                              Text('پاسخ دستیار', style: AppTextStyles.h2),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(_answer!, style: AppTextStyles.bodyMuted),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_results.length} نتیجه',
                          style: AppTextStyles.h2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_results.isEmpty)
                    GlassCard(
                      padding: const EdgeInsets.all(18),
                      child: Text(
                        'نتیجه‌ای یافت نشد. عبارت دیگری را امتحان کنید.',
                        style: AppTextStyles.bodyMuted,
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    ..._results.map((r) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _resultCard(r),
                        )),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color.withOpacity(0.85), color.withOpacity(0.55)]),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.bg, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextStyles.button.copyWith(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _welcome() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        GlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppColors.purpleDark, AppColors.purple]),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(Icons.auto_awesome_rounded, color: AppColors.bg, size: 34),
              ),
              const SizedBox(height: 16),
              Text('دستیار آموزشی آفلاین', style: AppTextStyles.h1),
              const SizedBox(height: 8),
              Text(
                'جستجوی هوشمند در محتوای آموزشی محلی این دستگاه. '
                'بدون نیاز به اینترنت کار می‌کند.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMuted,
              ),
              const SizedBox(height: 16),
              Text(
                'مثال‌ها: «یون»، «میتوز»، «قانون دوم نیوتون»، «مشتق»، «آرایه‌های ادبی»',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const _IndexStatusCard(),
      ],
    );
  }

  Widget _resultCard(SearchResult r) {
    final d = r.document;
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_typeIcon(d.type), color: AppColors.purple, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  d.title,
                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(d.preview, style: AppTextStyles.caption, maxLines: 3, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (d.subjectId != null) _metaChip(d.subjectId!),
              if (d.grade != null) _metaChip('پایه ${d.grade}'),
              if (d.track != null) _metaChip(_trackLabel(d.track!)),
              if (d.chapterNumber != null) _metaChip('فصل ${d.chapterNumber}'),
            ],
          ),
          if (d.sourceRef != null && d.sourceRef!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('مرجع: ${d.sourceRef}', style: AppTextStyles.caption),
          ],
        ],
      ),
    );
  }

  Widget _metaChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.blue.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: AppTextStyles.caption.copyWith(color: AppColors.blue)),
    );
  }

  String _trackLabel(String id) {
    switch (id) {
      case 'math':
        return 'ریاضی';
      case 'humanities':
        return 'انسانی';
      default:
        return 'تجربی';
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'subject':
        return Icons.menu_book_rounded;
      case 'chapter':
        return Icons.collections_bookmark_rounded;
      case 'lesson':
        return Icons.play_circle_outline_rounded;
      case 'note':
        return Icons.picture_as_pdf_rounded;
      case 'question':
        return Icons.quiz_rounded;
      default:
        return Icons.description_rounded;
    }
  }
}

class _IndexStatusCard extends ConsumerWidget {
  const _IndexStatusCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<Map<String, dynamic>>(
      future: ref.read(offlineAiProvider).indexStatus(),
      builder: (context, snapshot) {
        final data = snapshot.data;
        final documents = data?['documents'] as int? ?? 0;
        final indexedAt = data?['indexedAt'] as String?;
        return GlassCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(Icons.storage_rounded, color: AppColors.success, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('وضعیت فهرست محلی', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      '$documents سند فهرست‌بندی شده'
                      '${indexedAt != null ? ' • ${indexedAt.substring(0, 10)}' : ''}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
