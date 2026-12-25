import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_button.dart';
import '../../data/seed/seed_data.dart';
import '../../data/models/curriculum.dart';
import '../../services/storage_service.dart';

class GradebookScreen extends ConsumerStatefulWidget {
  const GradebookScreen({super.key});
  @override
  ConsumerState<GradebookScreen> createState() => _GradebookScreenState();
}

class _GradebookScreenState extends ConsumerState<GradebookScreen> {
  final _storage = StorageService();
  List<Map<String, dynamic>> _entries = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final data = await _storage.getGradeEntries();
    if (mounted) setState(() { _entries = data; _loading = false; });
  }

  Future<void> _addGrade() async {
    final title = TextEditingController();
    final score = TextEditingController();
    final maxScore = TextEditingController(text: '20');
    final role = ref.read(roleProvider);
    final canManage = role == 'school_manager' ||
        role == 'organization_manager' || role == 'admin';
    final availableSubjects = ref.read(curriculumProvider);
    if (!canManage || availableSubjects.isEmpty) return;
    String subject = availableSubjects.first.id;
    final ok = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, set) => AlertDialog(
      backgroundColor: AppColors.panel,
      title: const Text('ثبت نمره جدید'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان آزمون یا فعالیت')),
        DropdownButtonFormField<String>(value: subject, decoration: const InputDecoration(labelText: 'درس'), items: availableSubjects.map((s) => DropdownMenuItem(value: s.id, child: Text(s.title))).toList(), onChanged: (v) => set(() => subject = v ?? subject)),
        TextField(controller: score, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'نمره کسب‌شده')),
        TextField(controller: maxScore, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'از چند نمره؟')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره'))],
    )));
    final value = double.tryParse(score.text);
    final max = double.tryParse(maxScore.text);
    if (ok == true && title.text.trim().isNotEmpty && value != null && max != null && max > 0 && value >= 0 && value <= max) {
      final next = [..._entries, {'id': DateTime.now().microsecondsSinceEpoch.toString(), 'title': title.text.trim(), 'subjectId': subject, 'score': value, 'maxScore': max, 'date': DateTime.now().toIso8601String()}];
      await _storage.saveGradeEntries(next);
      if (mounted) setState(() => _entries = next);
    } else if (ok == true) {
      _message('نمره و سقف نمره را درست وارد کن.');
    }
    title.dispose(); score.dispose(); maxScore.dispose();
  }

  void _message(String m) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m))); }

  @override
  Widget build(BuildContext context) {
    ref.watch(activeStudentIdProvider);
    final role = ref.watch(roleProvider);
    final canManage = role == 'school_manager' ||
        role == 'organization_manager' || role == 'admin';
    final allSubjects = ref.watch(curriculumProvider);
    final profile = ref.watch(activeStudentProfileProvider).valueOrNull;
    final gradeValue = profile?['grade'];
    final trackValue = profile?['track']?.toString();
    final grade = AcademicGrade.values.where((g) => g.number == gradeValue);
    final track = AcademicTrack.values.where((t) => t.id == trackValue);
    final subjects = role == 'student' && grade.isNotEmpty && track.isNotEmpty
        ? allSubjects.where((s) => s.grade == grade.first && s.track == track.first).toList()
        : allSubjects;
    final averages = <String, List<double>>{};
    for (final e in _entries) {
      final maxScore = (e['maxScore'] as num?)?.toDouble() ?? 20;
      final score = (e['score'] as num?)?.toDouble() ?? 0;
      if (maxScore > 0) (averages[e['subjectId'] as String? ?? ''] ??= []).add(score / maxScore * 20);
    }
    final overall = _entries.isEmpty ? null : _entries.map((e) => ((e['score'] as num).toDouble() / max(1, (e['maxScore'] as num).toDouble())) * 20).reduce((a,b) => a+b) / _entries.length;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('دفتر نمرات و کارنامه')),
      floatingActionButton: canManage && subjects.isNotEmpty ? FloatingActionButton.extended(onPressed: _addGrade, backgroundColor: AppColors.purple, foregroundColor: AppColors.bg, icon: const Icon(Icons.add), label: const Text('ثبت نمره')) : null,
      body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 100), children: [
        GlassCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('میانگین کل', style: AppTextStyles.caption),
          const SizedBox(height: 6),
          Text(overall == null ? '—' : overall.toStringAsFixed(2), style: AppTextStyles.display.copyWith(color: AppColors.blue, fontSize: 34)),
          Text('محاسبه بر اساس نمره‌های ثبت‌شده از ۲۰', style: AppTextStyles.caption),
        ])),
        const SizedBox(height: 14),
        Text('میانگین درس‌ها', style: AppTextStyles.h2),
        const SizedBox(height: 8),
        ...subjects.map((s) {
          final list = averages[s.id] ?? [];
          final avg = list.isEmpty ? null : list.reduce((a,b) => a+b) / list.length;
          return Padding(padding: const EdgeInsets.only(bottom: 8), child: GlassCard(padding: const EdgeInsets.all(12), child: Row(children: [
            Expanded(child: Text(s.title, style: AppTextStyles.body)),
            Text(avg == null ? 'بدون نمره' : '${avg.toStringAsFixed(2)} از ۲۰', style: AppTextStyles.body.copyWith(color: avg == null ? AppColors.textMuted : AppColors.purple, fontWeight: FontWeight.bold)),
          ])));
        }),
        const SizedBox(height: 12),
        Text('ریز نمرات', style: AppTextStyles.h2),
        const SizedBox(height: 8),
        if (_entries.isEmpty) const EmptyGradesMessage(),
        ..._entries.reversed.map((e) {
          final subjectMatches = subjects.where((s) => s.id == e['subjectId']);
          final subject = subjectMatches.isEmpty ? 'درس ثبت‌شده' : subjectMatches.first.title;
          return Padding(padding: const EdgeInsets.only(bottom: 8), child: GlassCard(padding: const EdgeInsets.all(12), child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e['title'] as String? ?? '', style: AppTextStyles.body), Text(subject, style: AppTextStyles.caption)])),
            Text('${e['score']} / ${e['maxScore']}', style: AppTextStyles.h2.copyWith(color: AppColors.blue)),
            if (canManage) IconButton(onPressed: () async {
              final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
                backgroundColor: AppColors.panel,
                title: const Text('حذف نمره'),
                content: Text('«${e['title'] ?? ''}» برای همیشه حذف شود؟ این عملیات بازگشت‌پذیر نیست.'),
                actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف'))],
              ));
              if (ok != true) return;
              final next = _entries.where((x) => x['id'] != e['id']).toList();
              await _storage.saveGradeEntries(next);
              if (mounted) setState(() => _entries = next);
            }, icon: const Icon(Icons.delete_outline, color: AppColors.danger)),
          ])));
        }),
      ]),
    );
  }
}

class EmptyGradesMessage extends StatelessWidget {
  const EmptyGradesMessage({super.key});
  @override
  Widget build(BuildContext context) => const Padding(padding: EdgeInsets.all(18), child: Text('هنوز نمره‌ای ثبت نکرده‌ای. از دکمه ثبت نمره استفاده کن.', textAlign: TextAlign.center));
}

class ExamCalendarScreen extends ConsumerStatefulWidget {
  const ExamCalendarScreen({super.key});
  @override
  ConsumerState<ExamCalendarScreen> createState() => _ExamCalendarScreenState();
}

class _ExamCalendarScreenState extends ConsumerState<ExamCalendarScreen> {
  final _storage = StorageService();
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async { final v = await _storage.getExamCalendarEntries(); if (mounted) setState(() { _items = v; _loading = false; }); }

  Future<void> _add() async {
    final title = TextEditingController();
    final note = TextEditingController();
    final role = ref.read(roleProvider);
    final canManage = role == 'school_manager' ||
        role == 'organization_manager' || role == 'admin';
    final availableSubjects = ref.read(curriculumProvider);
    if (!canManage || availableSubjects.isEmpty) return;
    String subject = availableSubjects.first.id;
    DateTime date = DateTime.now().add(const Duration(days: 1));
    final ok = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, set) => AlertDialog(
      backgroundColor: AppColors.panel,
      title: const Text('افزودن امتحان'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان امتحان')),
        DropdownButtonFormField<String>(value: subject, decoration: const InputDecoration(labelText: 'درس'), items: availableSubjects.map((s) => DropdownMenuItem(value: s.id, child: Text(s.title))).toList(), onChanged: (v) => set(() => subject = v ?? subject)),
        ListTile(contentPadding: EdgeInsets.zero, title: const Text('تاریخ امتحان'), subtitle: Text('${Jalali.fromDateTime(date).year}/${Jalali.fromDateTime(date).month}/${Jalali.fromDateTime(date).day}'), trailing: const Icon(Icons.date_range), onTap: () async { final d = await showDatePicker(context: ctx, initialDate: date, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 730))); if (d != null) set(() => date = d); }),
        TextField(controller: note, decoration: const InputDecoration(labelText: 'توضیحات (اختیاری)')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره'))],
    )));
    if (ok == true && title.text.trim().isNotEmpty) {
      final next = [..._items, {'id': DateTime.now().microsecondsSinceEpoch.toString(), 'title': title.text.trim(), 'subjectId': subject, 'date': date.toIso8601String(), 'note': note.text.trim()}]
        ..sort((a,b) => DateTime.parse(a['date'] as String).compareTo(DateTime.parse(b['date'] as String)));
      await _storage.saveExamCalendarEntries(next);
      if (mounted) setState(() => _items = next);
    }
    title.dispose(); note.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(activeStudentIdProvider);
    final role = ref.watch(roleProvider);
    final canManage = role == 'school_manager' ||
        role == 'organization_manager' || role == 'admin';
    final allSubjects = ref.watch(curriculumProvider);
    final profile = ref.watch(activeStudentProfileProvider).valueOrNull;
    final gradeValue = profile?['grade'];
    final trackValue = profile?['track']?.toString();
    final grade = AcademicGrade.values.where((g) => g.number == gradeValue);
    final track = AcademicTrack.values.where((t) => t.id == trackValue);
    final subjects = role == 'student' && grade.isNotEmpty && track.isNotEmpty
        ? allSubjects.where((s) => s.grade == grade.first && s.track == track.first).toList()
        : allSubjects;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('تقویم امتحانات')),
      floatingActionButton: canManage && subjects.isNotEmpty ? FloatingActionButton.extended(onPressed: _add, backgroundColor: AppColors.purple, foregroundColor: AppColors.bg, icon: const Icon(Icons.add), label: const Text('ثبت برنامه امتحانی')) : null,
      body: _loading ? const Center(child: CircularProgressIndicator()) : _items.isEmpty
        ? const Center(child: Text('هنوز امتحانی در تقویم ثبت نشده است.'))
        : ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 100), children: _items.map((e) {
          final date = DateTime.tryParse(e['date'] as String? ?? '') ?? DateTime.now();
          final today = DateTime.now();
          final days = DateTime(date.year, date.month, date.day).difference(DateTime(today.year, today.month, today.day)).inDays;
          final subjectMatches = subjects.where((s) => s.id == e['subjectId']);
          final subject = subjectMatches.isEmpty ? 'درس ثبت‌شده' : subjectMatches.first.title;
          final when = days < 0 ? 'گذشته' : days == 0 ? 'امروز' : days == 1 ? 'فردا' : 'تا امتحان $days روز';
          return Padding(padding: const EdgeInsets.only(bottom: 10), child: GlassCard(padding: const EdgeInsets.all(14), child: Row(children: [
            Container(width: 54, height: 58, alignment: Alignment.center, decoration: BoxDecoration(color: AppColors.purple.withOpacity(.14), borderRadius: BorderRadius.circular(12)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text('${Jalali.fromDateTime(date).day}', style: AppTextStyles.h2.copyWith(color: AppColors.blue)), Text('${Jalali.fromDateTime(date).month}/${Jalali.fromDateTime(date).year}', style: AppTextStyles.caption)])),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e['title'] as String? ?? '', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold)), Text('$subject • $when', style: AppTextStyles.caption), if ((e['note'] as String? ?? '').isNotEmpty) Text(e['note'] as String, style: AppTextStyles.caption)])),
            if (canManage) IconButton(onPressed: () async {
              final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
                backgroundColor: AppColors.panel,
                title: const Text('حذف امتحان'),
                content: Text('«${e['title'] ?? ''}» از تقویم حذف شود؟'),
                actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف'))],
              ));
              if (ok != true) return;
              final next = _items.where((x) => x['id'] != e['id']).toList();
              await _storage.saveExamCalendarEntries(next);
              if (mounted) setState(() => _items = next);
            }, icon: const Icon(Icons.delete_outline, color: AppColors.danger)),
          ])));
        }).toList()),
    );
  }
}

class OfflineStudyAssistantScreen extends ConsumerStatefulWidget {
  const OfflineStudyAssistantScreen({super.key});
  @override
  ConsumerState<OfflineStudyAssistantScreen> createState() => _OfflineStudyAssistantScreenState();
}

class _OfflineStudyAssistantScreenState extends ConsumerState<OfflineStudyAssistantScreen> {
  final _question = TextEditingController();
  String _subject = 'biology';
  String _answer = '';
  String _source = '';
  bool _searched = false;

  String _normalize(String input) => input.toLowerCase()
    .replaceAll('ي', 'ی').replaceAll('ك', 'ک')
    .replaceAll(RegExp(r'[^\u0600-\u06FFa-z0-9\s]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ').trim();

  void _ask(List contents) {
    final q = _normalize(_question.text);
    if (q.isEmpty) return;
    const stopWords = {
      'از', 'به', 'و', 'در', 'را', 'با', 'برای', 'که', 'چیست', 'چه',
      'این', 'آن', 'یک', 'های', 'ها', 'می', 'شود', 'است', 'رو',
    };
    final terms = q.split(' ').where((w) => w.length > 1 && !stopWords.contains(w)).toSet();
    if (terms.isEmpty) {
      setState(() {
        _answer = 'لطفاً نام مبحث یا چند کلمه اصلی سؤال را هم بنویس.';
        _source = '';
        _searched = true;
      });
      return;
    }

    final matches = contents.where((c) => c.subjectId == _subject).map((c) {
      final text = _normalize('${c.title} ${c.body}');
      var score = 0;
      for (final term in terms) {
        if (text.contains(term)) score += term.length > 4 ? 3 : 1;
      }
      if (text.contains(q)) score += 10;
      return (item: c, score: score);
    }).where((m) => m.score > 0).toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    if (matches.isEmpty) {
      setState(() {
        _answer = 'در محتوای ثبت‌شده توسط مدیر برای این درس، متن مرتبطی پیدا نکردم. شاید لازم باشد مدیر جزوه یا متن این مبحث را اضافه کند.';
        _source = '';
        _searched = true;
      });
      return;
    }

    final sentenceMatches = <({String text, int score, String title})>[];
    for (final match in matches.take(3)) {
      final sentences = match.item.body
          .split(RegExp(r'(?<=[.!؟۔])\s+|[\n]+'))
          .where((s) => s.trim().isNotEmpty);
      for (final sentence in sentences) {
        final normalized = _normalize(sentence);
        final score = terms.where((term) => normalized.contains(term)).length;
        if (score > 0) {
          sentenceMatches.add((text: sentence.trim(), score: score, title: match.item.title));
        }
      }
    }
    sentenceMatches.sort((a, b) => b.score.compareTo(a.score));
    final selected = <String>[];
    for (final item in sentenceMatches) {
      if (!selected.contains(item.text) && selected.length < 5) selected.add(item.text);
    }
    final sources = matches.take(3).map((m) => m.item.title).toSet().join('، ');
    setState(() {
      _answer = selected.isEmpty
          ? matches.first.item.body
          : selected.join('\n\n');
      _source = sources;
      _searched = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final contents = ref.watch(learningContentProvider);
    final contentLoaded = ref.watch(learningContentLoadedProvider);
    final subjects = SeedData.subjects();
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('دستیار هوشمند آفلاین')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 28), children: [
        GlassCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.offline_bolt_rounded, color: AppColors.blue), const SizedBox(width: 8), Text('پاسخ‌گو بر پایه محتوای مدیر', style: AppTextStyles.h2)]),
          const SizedBox(height: 8),
          Text('سؤالت را بنویس و درس را مشخص کن. دستیار، عبارت‌ها و جمله‌های مرتبط را از متن‌های ذخیره‌شده همین برنامه پیدا می‌کند؛ اینترنت لازم نیست.', style: AppTextStyles.caption.copyWith(height: 1.7)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(value: _subject, decoration: const InputDecoration(labelText: 'درس موردنظر'), items: subjects.map((s) => DropdownMenuItem(value: s.id, child: Text(s.title))).toList(), onChanged: (v) => setState(() => _subject = v ?? _subject)),
          const SizedBox(height: 10),
          TextField(controller: _question, minLines: 2, maxLines: 4, decoration: const InputDecoration(hintText: 'مثلاً: فتوسنتز چیست؟', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          GlassButton(label: 'جست‌وجو و پاسخ', icon: Icons.search_rounded, color1: AppColors.purple, color2: AppColors.blue, enabled: contentLoaded, onPressed: () => _ask(contents)),
        ])),
        if (_searched) ...[
          const SizedBox(height: 14),
          GlassCard(padding: const EdgeInsets.all(16), borderColor: AppColors.blue.withOpacity(.35), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('پاسخ از محتوای ذخیره‌شده', style: AppTextStyles.h2.copyWith(color: AppColors.blue)),
            const SizedBox(height: 10),
            Text(_answer, style: AppTextStyles.body.copyWith(height: 1.8)),
            if (_source.isNotEmpty) ...[const SizedBox(height: 12), Text('منبع: $_source', style: AppTextStyles.caption)],
          ])),
        ],
        if (!contentLoaded) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
        const SizedBox(height: 12),
        Text('تعداد متن‌های در دسترس: ${contents.where((c) => c.subjectId == _subject).length}', style: AppTextStyles.caption),
      ]),
    );
  }

  @override
  void dispose() { _question.dispose(); super.dispose(); }
}
