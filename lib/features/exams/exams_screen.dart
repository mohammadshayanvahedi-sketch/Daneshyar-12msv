
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_button.dart';
import '../../data/models/exam.dart';
import '../../data/models/curriculum.dart';
import '../../data/seed/seed_data.dart';
import '../../services/storage_service.dart';

final examsProvider = StateNotifierProvider<ExamsNotifier, AsyncValue<List<Exam>>>(
  (ref) { ref.watch(activeStudentIdProvider); return ExamsNotifier(ref.watch(storageProvider)); },
);

class ExamsNotifier extends StateNotifier<AsyncValue<List<Exam>>> {
  ExamsNotifier(this.storage) : super(const AsyncValue.loading()) {
    _load();
  }

  final StorageService storage;

  Future<void> _load() async {
    try {
      final List<Exam> list = await storage.getExams();
      if (mounted) state = AsyncValue.data(list);
    } catch (e, st) {
      if (mounted) state = AsyncValue.error(e, st);
    }
  }

  Future<void> _save(List<Exam> list) async {
    state = AsyncValue.data(list);
    await storage.saveExams(list);
  }

  Future<void> put(Exam e) async {
    final List<Exam> list = <Exam>[...(state.value ?? <Exam>[])];
    final i = list.indexWhere((x) => x.id == e.id);

    if (i < 0) {
      list.add(e);
    } else {
      list[i] = e;
    }

    await _save(list);
  }

  Future<void> remove(String id) async {
    final List<Exam> list = (state.value ?? <Exam>[])
        .where((e) => e.id != id)
        .toList();

    await _save(list);
  }
}

class ExamsScreen extends ConsumerWidget {
  const ExamsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final managed = ref.watch(examsProvider);
    final profile = ref.watch(activeStudentProfileProvider).valueOrNull;
    final curriculum = ref.watch(curriculumProvider);
    final allExams = <Exam>[..._samples, ...(managed.valueOrNull ?? <Exam>[])];
    final List<Exam> exams = profile == null ? allExams : allExams.where((exam) =>
      exam.grade == int.tryParse(profile['grade']?.toString() ?? '') &&
      exam.track == profile['track']?.toString()).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('آزمون‌ها'),
        automaticallyImplyLeading: true,
      ),
      body: managed.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (_) => ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            GlassCard(
              padding: const EdgeInsets.all(14),
              child: Text(
                'آزمون‌های نمونه و آزمون‌های ساخته‌شده توسط مدیریت به‌صورت آفلاین در دسترس‌اند.',
                style: AppTextStyles.caption,
              ),
            ),
            const SizedBox(height: 12),
            if (exams.isEmpty)
              const Center(child: Text('هنوز آزمونی ثبت نشده است')),
            ...exams.map(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.title, style: AppTextStyles.h2),
                      const SizedBox(height: 5),
                      Text(
                        '${_subjectTitle(curriculum, e.subjectId)} • ${e.chapter.isEmpty ? 'بدون فصل' : e.chapter} • نوبت ${e.term} • ${e.questions.length} سؤال',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: 12),
                      GlassButton(
                        label: 'شروع آزمون',
                        icon: Icons.play_arrow_rounded,
                        color1: AppColors.blue,
                        color2: AppColors.purple,
                        onPressed: () => _takeExam(context, e),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminExamsScreen extends ConsumerWidget {
  const AdminExamsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(examsProvider);
    final curriculum = ref.watch(curriculumProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('مدیریت آزمون‌ها')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.purple,
        foregroundColor: AppColors.bg,
        onPressed: curriculum.isEmpty ? null : () => _editExam(context, ref),
        child: const Icon(Icons.add),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (list) => list.isEmpty
            ? const Center(child: Text('هنوز آزمونی نساخته‌اید.'))
            : ListView(
                padding: const EdgeInsets.all(18),
                children: list
                    .map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GlassCard(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      e.title,
                                      style: AppTextStyles.body.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      '${_subject(e.subjectId)} • ${e.questions.length} سؤال',
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => _editExam(
                                  context,
                                  ref,
                                  exam: e,
                                ),
                                icon: const Icon(
                                  Icons.edit,
                                  color: AppColors.blue,
                                ),
                              ),
                              IconButton(
                                onPressed: () =>
                                    ref.read(examsProvider.notifier).remove(e.id),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AppColors.danger,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
      ),
    );
  }
}

Future<void> _editExam(
  BuildContext context,
  WidgetRef ref, {
  Exam? exam,
}) async {
  final title = TextEditingController(text: exam?.title ?? '');
  final chapter = TextEditingController(text: exam?.chapter ?? '');

  var grade = AcademicGrade.values.firstWhere((g) => g.number == (exam?.grade ?? 10));
  var track = AcademicTrack.values.firstWhere((t) => t.id == (exam?.track ?? 'experimental'), orElse: () => AcademicTrack.experimental);
  var term = exam?.term ?? 'اول';
  final subjects = ref.read(curriculumProvider);
  var availableSubjects = subjects.where((s) => s.grade == grade && s.track == track && !s.archived).toList();
  String subject = availableSubjects.any((s) => s.id == exam?.subjectId) ? exam!.subjectId : (availableSubjects.isNotEmpty ? availableSubjects.first.id : '');

  final List<_QuestionDraft> qs = [];

  for (final q in exam?.questions ?? <ExamQuestion>[]) {
    qs.add(_QuestionDraft.from(q));
  }

  if (qs.isEmpty) qs.add(_QuestionDraft());

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text(exam == null ? 'ساخت آزمون' : 'ویرایش آزمون'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'عنوان آزمون'),
                ),
                DropdownButtonFormField<AcademicGrade>(
                  value: grade,
                  decoration: const InputDecoration(labelText: 'پایه تحصیلی'),
                  items: [for (final g in AcademicGrade.values) DropdownMenuItem(value: g, child: Text(g.title))],
                  onChanged: (v) => set(() {
                    grade = v ?? grade;
                    availableSubjects = subjects.where((s) => s.grade == grade && s.track == track && !s.archived).toList();
                    subject = availableSubjects.isEmpty ? '' : availableSubjects.first.id;
                  }),
                ),
                DropdownButtonFormField<AcademicTrack>(
                  value: track,
                  decoration: const InputDecoration(labelText: 'رشته تحصیلی'),
                  items: [for (final t in AcademicTrack.values) DropdownMenuItem(value: t, child: Text(t.title))],
                  onChanged: (v) => set(() {
                    track = v ?? track;
                    availableSubjects = subjects.where((s) => s.grade == grade && s.track == track && !s.archived).toList();
                    subject = availableSubjects.isEmpty ? '' : availableSubjects.first.id;
                  }),
                ),
                DropdownButtonFormField<String>(
                  value: availableSubjects.any((s) => s.id == subject) ? subject : null,
                  decoration: const InputDecoration(labelText: 'درس / کتاب'),
                  items: [for (final s in availableSubjects) DropdownMenuItem(value: s.id, child: Text(s.title))],
                  onChanged: (v) => set(() => subject = v ?? subject),
                ),
                DropdownButtonFormField<String>(
                  value: term,
                  decoration: const InputDecoration(labelText: 'نوبت امتحانی'),
                  items: const [
                    DropdownMenuItem(value: 'اول', child: Text('نوبت اول')),
                    DropdownMenuItem(value: 'دوم', child: Text('نوبت دوم')),
                  ],
                  onChanged: (v) => set(() => term = v ?? term),
                ),
                TextField(
                  controller: chapter,
                  decoration: const InputDecoration(labelText: 'فصل'),
                ),
                const SizedBox(height: 12),
                ...qs.asMap().entries.map((entry) {
                  final i = entry.key;
                  final q = entry.value;

                  return Card(
                    color: AppColors.panel,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'سؤال ${i + 1}',
                                  style: AppTextStyles.body,
                                ),
                              ),
                              IconButton(
                                onPressed: qs.length > 1
                                    ? () => set(() => qs.removeAt(i))
                                    : null,
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AppColors.danger,
                                ),
                              ),
                            ],
                          ),
                          TextField(
                            controller: q.text,
                            decoration: const InputDecoration(labelText: 'متن سؤال'),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: false);
                              if (picked == null || picked.files.single.path == null) return;
                              final dir = await getApplicationDocumentsDirectory();
                              final folder = Directory('${dir.path}/daneshyar_exam_images');
                              await folder.create(recursive: true);
                              final ext = picked.files.single.extension ?? 'jpg';
                              final target = File('${folder.path}/${DateTime.now().microsecondsSinceEpoch}.$ext');
                              await File(picked.files.single.path!).copy(target.path);
                              set(() => q.imagePath = target.path);
                            },
                            icon: const Icon(Icons.image_outlined),
                            label: Text(q.imagePath == null ? 'افزودن تصویر به سؤال' : 'تغییر تصویر سؤال'),
                          ),
                          if (q.imagePath != null && File(q.imagePath!).existsSync())
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Image.file(File(q.imagePath!), height: 110, fit: BoxFit.contain),
                            ),
                          ...List.generate(
                            4,
                            (j) => TextField(
                              controller: q.options[j],
                              decoration: InputDecoration(
                                labelText: 'گزینه ${j + 1}',
                              ),
                            ),
                          ),
                          DropdownButtonFormField<int>(
                            value: q.correct,
                            decoration: const InputDecoration(
                              labelText: 'گزینه صحیح',
                            ),
                            items: List.generate(
                              4,
                              (j) => DropdownMenuItem(
                                value: j,
                                child: Text('گزینه ${j + 1}'),
                              ),
                            ),
                            onChanged: (v) =>
                                set(() => q.correct = v ?? 0),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                TextButton.icon(
                  onPressed: () => set(() => qs.add(_QuestionDraft())),
                  icon: const Icon(Icons.add),
                  label: const Text('افزودن سؤال'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ذخیره آزمون'),
          ),
        ],
      ),
    ),
  );

  if (ok == true &&
      title.text.trim().isNotEmpty &&
      subject.isNotEmpty &&
      qs.every(
        (q) =>
            q.text.text.trim().isNotEmpty &&
            q.options.every((o) => o.text.trim().isNotEmpty),
      )) {
    final List<ExamQuestion> questions = qs
        .map(
          (q) => ExamQuestion(
            id: DateTime.now().microsecondsSinceEpoch.toString() +
                q.text.text.hashCode.toString(),
            text: q.text.text.trim(),
            options: q.options.map((o) => o.text.trim()).toList(),
            correctIndex: q.correct,
            imagePath: q.imagePath,
          ),
        )
        .toList();

    await ref.read(examsProvider.notifier).put(
          Exam(
            id: exam?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
            subjectId: subject,
            title: title.text.trim(),
            chapter: chapter.text.trim(),
            questions: questions,
            grade: grade.number,
            track: track.id,
            term: term,
            isSample: true,
          ),
        );
  }

  title.dispose();
  chapter.dispose();

  for (final q in qs) {
    q.dispose();
  }
}

class _QuestionDraft {
  _QuestionDraft()
      : text = TextEditingController(),
        options = List.generate(4, (_) => TextEditingController());

  factory _QuestionDraft.from(ExamQuestion q) {
    final d = _QuestionDraft();
    d.text.text = q.text;

    for (var i = 0; i < 4 && i < q.options.length; i++) {
      d.options[i].text = q.options[i];
    }

    d.correct = q.correctIndex.clamp(0, 3).toInt();
    d.imagePath = q.imagePath;

    return d;
  }

  final TextEditingController text;
  final List<TextEditingController> options;
  int correct = 0;
  String? imagePath;

  void dispose() {
    text.dispose();
    for (final o in options) {
      o.dispose();
    }
  }
}

Future<void> _takeExam(BuildContext context, Exam exam) async {
  if (exam.questions.isEmpty) return;

  final List<int?> answers =
      List<int?>.filled(exam.questions.length, null);

  var index = 0;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) {
        final q = exam.questions[index];

        return AlertDialog(
          title: Text('${exam.title}\nسؤال ${index + 1} از ${exam.questions.length}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(q.text, style: AppTextStyles.body),
              if (q.imagePath != null && File(q.imagePath!).existsSync()) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(File(q.imagePath!), fit: BoxFit.contain),
                ),
              ],
              const SizedBox(height: 12),
              ...List.generate(
                4,
                (i) => RadioListTile<int>(
                  dense: true,
                  value: i,
                  groupValue: answers[index],
                  title: Text(q.options[i]),
                  onChanged: (v) => set(() => answers[index] = v),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: index > 0 ? () => set(() => index--) : null,
              child: const Text('قبلی'),
            ),
            if (index < exam.questions.length - 1)
              FilledButton(
                onPressed: () => set(() => index++),
                child: const Text('بعدی'),
              )
            else
              FilledButton(
                onPressed: () async {
                  final correct = answers.asMap().entries
                      .where(
                        (e) =>
                            e.value ==
                            exam.questions[e.key].correctIndex,
                      )
                      .length;

                  final wrong = answers.asMap().entries
                      .where(
                        (e) =>
                            e.value != null &&
                            e.value !=
                                exam.questions[e.key].correctIndex,
                      )
                      .length;

                  final blank = answers.where((a) => a == null).length;

                  // Save every completed exam attempt to this student's local gradebook.
                  final storage = StorageService();
                  final entries = await storage.getGradeEntries();
                  entries.add({
                    'id': DateTime.now().microsecondsSinceEpoch.toString(),
                    'title': exam.title,
                    'subjectId': exam.subjectId,
                    'score': correct,
                    'maxScore': exam.questions.length,
                    'date': DateTime.now().toIso8601String(),
                  });
                  await storage.saveGradeEntries(entries);

                  Navigator.pop(ctx);

                  showDialog<void>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('نتیجه آزمون'),
                      content: Text(
                        'نمره: $correct/${exam.questions.length}\n'
                        'پاسخ صحیح: $correct\n'
                        'پاسخ غلط: $wrong\n'
                        'بدون پاسخ: $blank',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c),
                          child: const Text('بستن'),
                        ),
                      ],
                    ),
                  );
                },
                child: const Text('ثبت و تصحیح'),
              ),
          ],
        );
      },
    ),
  );
}

String _subjectTitle(List<CurriculumSubject> subjects, String id) {
  final matches = subjects.where((s) => s.id == id).toList();
  return matches.isEmpty ? _subject(id) : matches.first.title;
}

String _subject(String id) =>
    SeedData.subjects().firstWhere(
      (s) => s.id == id,
      orElse: () => SeedData.subjects().first,
    ).title;

final List<Exam> _samples = [
  Exam(
    id: 'math_1',
    subjectId: 'math',
    title: 'آزمون نمونه — فصل ۱ ریاضی',
    chapter: 'فصل ۱',
    questions: [
      ExamQuestion(
        id: 'q1',
        text: 'مجموعه {۱، ۲، ۳} چند عضو دارد؟',
        options: ['۱', '۲', '۳', '۴'],
        correctIndex: 2,
      ),
      ExamQuestion(
        id: 'q2',
        text: 'نماد مجموع (∑) برای چه چیزی استفاده می‌شود؟',
        options: ['تفاضل', 'جمع دنباله', 'ضرب', 'توان'],
        correctIndex: 1,
      ),
      ExamQuestion(
        id: 'q3',
        text: 'دنباله ۲، ۴، ۶، ... از چه نوعی است؟',
        options: ['هندسی', 'متناهی', 'حسابی', 'تصادفی'],
        correctIndex: 2,
      ),
    ],
  ),
  Exam(
    id: 'physics_1',
    subjectId: 'physics',
    title: 'آزمون نمونه — فصل ۱ فیزیک',
    chapter: 'فصل ۱',
    questions: [
      ExamQuestion(
        id: 'q1',
        text: 'یکای طول در SI چیست؟',
        options: ['گرم', 'متر', 'ثانیه', 'کلوین'],
        correctIndex: 1,
      ),
      ExamQuestion(
        id: 'q2',
        text: 'سرعت برابر است با:',
        options: [
          'جابه‌جایی × زمان',
          'جابه‌جایی ÷ زمان',
          'جرم × شتاب',
          'نیرو ÷ شتاب',
        ],
        correctIndex: 1,
      ),
    ],
  ),
];
