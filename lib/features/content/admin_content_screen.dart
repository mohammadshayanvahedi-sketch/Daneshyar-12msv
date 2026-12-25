import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/dana_guide.dart';
import '../../data/models/learning_content.dart';
import '../../data/models/curriculum.dart';
import '../teacher/teacher_scope.dart';

class AdminContentScreen extends ConsumerStatefulWidget {
  const AdminContentScreen({super.key, this.initialSubjectId});
  final String? initialSubjectId;
  @override
  ConsumerState<AdminContentScreen> createState() => _AdminContentScreenState();
}

class _AdminContentScreenState extends ConsumerState<AdminContentScreen> {
  String? _filterSubjectId;
  bool _initialScopeApplied = false;
  AcademicGrade _grade = AcademicGrade.grade10;
  AcademicTrack _track = AcademicTrack.experimental;

  @override
  Widget build(BuildContext context) {
    if (!_initialScopeApplied) {
      final requested = widget.initialSubjectId;
      if (requested != null) {
        final matches = ref.read(curriculumProvider).where((s) => s.id == requested);
        if (matches.isNotEmpty) {
          _grade = matches.first.grade;
          _track = matches.first.track;
        }
      }
      _initialScopeApplied = true;
    }
    final role = ref.watch(roleProvider);
    final teacherId = ref.watch(currentTeacherIdProvider);
    final teacherMatches = ref.watch(teachersProvider)
        .where((item) => item.id == teacherId);
    final teacher = teacherMatches.isEmpty ? null : teacherMatches.first;
    final allowedGrades = role == 'teacher'
        ? teacherAllowedGrades(teacher) : AcademicGrade.values;
    final allowedTracks = role == 'teacher'
        ? teacherAllowedTracks(teacher) : AcademicTrack.values;
    if (role == 'teacher' && (allowedGrades.isEmpty || allowedTracks.isEmpty)) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('دسترسی آموزشی معلم')),
        body: const Center(child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('مدیر هنوز پایه و رشته مجاز را برای حساب شما تعیین نکرده است.'),
        )),
      );
    }
    if (!allowedGrades.contains(_grade) && allowedGrades.isNotEmpty) {
      _grade = allowedGrades.first;
    }
    if (!allowedTracks.contains(_track) && allowedTracks.isNotEmpty) {
      _track = allowedTracks.first;
    }
    final subjects = ref.watch(curriculumProvider)
        .where((s) => s.grade == _grade && s.track == _track && !s.archived)
        .toList();
    final contents = ref.watch(learningContentProvider);
    final loaded = ref.watch(learningContentLoadedProvider);
    final subjectIds = subjects.map((s) => s.id).toSet();
    final activeSubjectId = _filterSubjectId ?? widget.initialSubjectId;
    if (activeSubjectId != null && activeSubjectId.isNotEmpty && subjectIds.contains(activeSubjectId)) {
      subjectIds.removeWhere((id) => id != activeSubjectId);
    }
    final visible = contents.where((c) =>
        subjectIds.contains(c.subjectId) &&
        (role != 'teacher' || (c.allClassesInGradeTrack || (teacher?.classes.any((assigned) => normalizeClassroomScope(assigned) == normalizeClassroomScope(c.classId)) ?? false))))
      .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('مدیریت جزوه و منابع آموزشی')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: subjects.isEmpty ? null : () => _edit(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('افزودن منبع'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
        children: [
          DanaGuide(role: ref.watch(roleProvider) ?? 'school_manager', message: 'پایه و رشته را انتخاب کن تا منابع فقط برای همان گروه ثبت شوند؛ عکس صفحه و توضیحات را هم اضافه کن.'),
          GlassCard(padding: const EdgeInsets.all(14), child: Column(children: [
            DropdownButtonFormField<AcademicGrade>(
              value: _grade,
              decoration: const InputDecoration(labelText: 'پایه تحصیلی'),
              items: [for (final g in allowedGrades) DropdownMenuItem(value: g, child: Text(g.label))],
              onChanged: (v) => setState(() => _grade = v ?? _grade),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<AcademicTrack>(
              value: _track,
              decoration: const InputDecoration(labelText: 'رشته تحصیلی'),
              items: [for (final t in allowedTracks) DropdownMenuItem(value: t, child: Text(t.title))],
              onChanged: (v) => setState(() => _track = v ?? _track),
            ),
          ])),
          const SizedBox(height: 14),
          if (activeSubjectId != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => setState(() => _filterSubjectId = ''),
                  icon: const Icon(Icons.clear_rounded),
                  label: const Text('نمایش همه کتاب‌ها'),
                ),
              ),
            ),
          Text('منابع پایه ${_grade.title} • ${_track.title}', style: AppTextStyles.h2),
          const SizedBox(height: 8),
          if (!loaded)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else if (subjects.isEmpty)
            const GlassCard(padding: EdgeInsets.all(18), child: Text('ابتدا در مدیریت کتاب‌ها برای این پایه و رشته، کتاب یا درس اضافه کنید.'))
          else if (visible.isEmpty)
            const GlassCard(padding: EdgeInsets.all(18), child: Text('برای این پایه و رشته هنوز جزوه یا منبعی ثبت نشده است.'))
          else
            ...visible.map((item) {
              final subject = subjects.firstWhere((s) => s.id == item.subjectId);
              final chapterMatches = subject.chapters.where((c) => c.number == item.chapterNumber).toList();
              final chapter = chapterMatches.isEmpty ? null : chapterMatches.first;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  onTap: () => _edit(existing: item),
                  padding: const EdgeInsets.all(13),
                  child: Row(children: [
                    if (item.pageImagePath != null && File(item.pageImagePath!).existsSync())
                      ClipRRect(borderRadius: BorderRadius.circular(9), child: Image.file(File(item.pageImagePath!), width: 52, height: 64, fit: BoxFit.cover))
                    else
                      const Icon(Icons.description_outlined, color: AppColors.purple, size: 34),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(item.title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                      Text('${subject.title} • ${item.type.learningContentLabel}', style: AppTextStyles.caption),
                      if (chapter != null) Text('فصل ${chapter.number}: ${chapter.title}', style: AppTextStyles.caption),
                      if (item.lessonTitle != null) Text('درس: ${item.lessonTitle}', style: AppTextStyles.caption),
                      if (item.pageNumber != null) Text('صفحه: ${item.pageNumber}', style: AppTextStyles.caption),
                      if (item.type == 'question' && item.term != null) Text('نوبت ${item.term}', style: AppTextStyles.caption),
                      if (item.pageImagePath != null) const Text('دارای تصویر صفحه کتاب', style: TextStyle(fontSize: 11, color: AppColors.blue)),
                      if (item.attachmentPath != null) const Text('دارای فایل پیوست', style: TextStyle(fontSize: 11, color: AppColors.blue)),
                    ])),
                    IconButton(
                      tooltip: 'حذف منبع',
                      onPressed: () => _delete(item),
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                    ),
                  ]),
                ),
              );
            }),
        ],
      ),
    );
  }

  Future<String?> _copyPageImage() async {
    final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: false);
    if (picked == null || picked.files.single.path == null) return null;
    final directory = await getApplicationDocumentsDirectory();
    final folder = Directory('${directory.path}/daneshyar_learning_pages');
    await folder.create(recursive: true);
    final source = File(picked.files.single.path!);
    final safeName = picked.files.single.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final target = File('${folder.path}/${DateTime.now().microsecondsSinceEpoch}_$safeName');
    await source.copy(target.path);
    return target.path;
  }

  Future<String?> _copyPdfAttachment() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: false,
    );
    if (picked == null || picked.files.single.path == null) return null;
    final directory = await getApplicationDocumentsDirectory();
    final folder = Directory('${directory.path}/daneshyar_learning_pdfs');
    await folder.create(recursive: true);
    final source = File(picked.files.single.path!);
    final safeName = picked.files.single.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final target = File('${folder.path}/${DateTime.now().microsecondsSinceEpoch}_$safeName');
    await source.copy(target.path);
    return target.path;
  }

  Future<void> _edit({LearningContent? existing}) async {
    final role = ref.read(roleProvider);
    final teacherId = ref.read(currentTeacherIdProvider);
    final matches = ref.read(teachersProvider).where((t) => t.id == teacherId);
    final teacher = matches.isEmpty ? null : matches.first;
    final allowedGrades = role == 'teacher'
        ? teacherAllowedGrades(teacher) : AcademicGrade.values;
    final allowedTracks = role == 'teacher'
        ? teacherAllowedTracks(teacher) : AcademicTrack.values;
    final assignedClasses = teacher?.classes ?? const <String>[];
    final studentProfiles = await ref.read(storageProvider).getStudentProfiles();
    // Read the manager-created class directory directly. A newly created class
    // must be selectable for content even before its first student is assigned.
    final prefs = await SharedPreferences.getInstance();
    final classRaw = prefs.getString('daneshyar_v12_classes');
    final managedClassRows = <Map<String, dynamic>>[];
    if (classRaw != null && classRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(classRaw);
        if (decoded is List) {
          managedClassRows.addAll(
            decoded.whereType<Map>().map((row) => Map<String, dynamic>.from(row)),
          );
        }
      } catch (_) {
        // Keep profile-derived legacy class values available below.
      }
    }
    List<String> classesFor(AcademicGrade targetGrade, AcademicTrack targetTrack) {
      final values = <String>{
        ...managedClassRows.where((row) =>
            int.tryParse(row['grade']?.toString() ?? '') == targetGrade.number &&
            row['track']?.toString() == targetTrack.id)
          .map((row) => (row['id'] ?? '').toString().trim())
          .where((value) => value.isNotEmpty),
        ...studentProfiles.where((profile) =>
            int.tryParse(profile['grade']?.toString() ?? '') == targetGrade.number &&
            profile['track']?.toString() == targetTrack.id)
          .map((profile) => (profile['classroom'] ?? '').toString().trim())
          .where((value) => value.isNotEmpty),
      };
      final sorted = values.toList()..sort();
      return sorted;
    }
    String classLabel(String id) {
      final matches = managedClassRows.where((row) => row['id']?.toString() == id);
      return matches.isEmpty ? id : (matches.first['name'] ?? id).toString();
    }
    if (role == 'teacher' && assignedClasses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('مدیر هنوز کلاسی برای شما تعیین نکرده است.')),
      );
      return;
    }
    final allSubjects = ref.read(curriculumProvider).where((s) =>
        !s.archived && allowedGrades.contains(s.grade) &&
        allowedTracks.contains(s.track)).toList();
    if (allSubjects.isEmpty) return;
    final title = TextEditingController(text: existing?.title ?? '');
    final body = TextEditingController(text: existing?.body ?? '');
    final pageNumberController = TextEditingController(text: existing?.pageNumber?.toString() ?? '');
    final classController = TextEditingController(
      text: existing?.classId ??
          (assignedClasses.isNotEmpty ? assignedClasses.first : ''),
    );
    var selectedClass = classController.text.trim();
    var allClassesInGradeTrack = existing?.allClassesInGradeTrack ?? false;
    var grade = existing == null ? _grade : allSubjects.firstWhere((s) => s.id == existing.subjectId, orElse: () => allSubjects.first).grade;
    var track = existing == null ? _track : allSubjects.firstWhere((s) => s.id == existing.subjectId, orElse: () => allSubjects.first).track;
    var available = allSubjects.where((s) => s.grade == grade && s.track == track).toList();
    final requestedSubject = existing?.subjectId ?? widget.initialSubjectId;
    var subjectId = available.any((s) => s.id == requestedSubject) ? requestedSubject! : (available.isEmpty ? allSubjects.first.id : available.first.id);
    var type = existing?.type ?? 'note';
    var term = existing?.term ?? 'اول';
    int? chapter = existing?.chapterNumber;
    String? imagePath = existing?.pageImagePath;
    bool removeImage = false;
    String? attachmentPath = existing?.attachmentPath;
    String? attachmentName = existing?.attachmentName;
    bool removeAttachment = false;
    String? lessonTitle = existing?.lessonTitle;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (ctx, setDialog) {
        available = allSubjects.where((s) => s.grade == grade && s.track == track).toList();
        final managerClasses = classesFor(grade, track);
        final oldClass = existing?.classId?.trim() ?? '';
        if (role != 'teacher' &&
            oldClass.isNotEmpty &&
            !managerClasses.any((value) =>
                normalizeClassroomScope(value) == normalizeClassroomScope(oldClass))) {
          managerClasses.add(oldClass);
        }
        final classOptions = role == 'teacher'
            ? assignedClasses
            : managerClasses;
        if (classOptions.isNotEmpty &&
            !classOptions.any((value) => normalizeClassroomScope(value) == normalizeClassroomScope(selectedClass))) {
          selectedClass = classOptions.first;
        }
        if (!available.any((s) => s.id == subjectId) && available.isNotEmpty) {
          subjectId = available.first.id;
          chapter = null;
        }
        final selectedMatches = available.where((s) => s.id == subjectId).toList();
        final selected = selectedMatches.isEmpty ? null : selectedMatches.first;
        final chapters = selected?.chapters ?? const <CurriculumChapter>[];
        return AlertDialog(
          backgroundColor: AppColors.panel,
          title: Text(existing == null ? 'افزودن جزوه یا منبع' : 'ویرایش منبع'),
          content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<AcademicGrade>(
              value: grade,
              decoration: const InputDecoration(labelText: 'پایه'),
              items: [for (final g in allowedGrades) DropdownMenuItem(value: g, child: Text(g.label))],
              onChanged: (v) => setDialog(() { grade = v ?? grade; }),
            ),
            DropdownButtonFormField<AcademicTrack>(
              value: track,
              decoration: const InputDecoration(labelText: 'رشته'),
              items: [for (final t in allowedTracks) DropdownMenuItem(value: t, child: Text(t.title))],
              onChanged: (v) => setDialog(() { track = v ?? track; }),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: allClassesInGradeTrack,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('همه کلاس‌های این پایه و رشته'),
              subtitle: const Text('محتوا برای تمام کلاس‌های همین پایه و رشته نمایش داده می‌شود.'),
              onChanged: (value) => setDialog(() => allClassesInGradeTrack = value ?? false),
            ),
            if (!allClassesInGradeTrack && classOptions.isNotEmpty)
              DropdownButtonFormField<String>(
                value: classOptions.firstWhere(
                  (value) => normalizeClassroomScope(value) == normalizeClassroomScope(selectedClass),
                  orElse: () => classOptions.first,
                ),
                decoration: const InputDecoration(labelText: 'کلاس مقصد *'),
                items: [for (final value in classOptions) DropdownMenuItem(value: value, child: Text(classLabel(value)))],
                onChanged: (v) => setDialog(() => selectedClass = v ?? selectedClass),
              )
            else if (!allClassesInGradeTrack)
              TextField(
                controller: classController,
                textDirection: TextDirection.rtl,
                decoration: const InputDecoration(
                  labelText: 'کلاس مقصد * (نام دقیق کلاس)',
                  helperText: 'برای نمایش به دانش‌آموز، این نام باید با کلاس پروفایل او یکی باشد.',
                ),
                onChanged: (v) => selectedClass = v.trim(),
              ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: available.any((s) => s.id == subjectId) ? subjectId : null,
              decoration: const InputDecoration(labelText: 'کتاب / درس'),
              items: [for (final s in available) DropdownMenuItem(value: s.id, child: Text(s.title))],
              onChanged: (v) => setDialog(() { if (v != null) { subjectId = v; chapter = null; lessonTitle = null; } }),
            ),
            DropdownButtonFormField<String>(
              value: type,
              decoration: const InputDecoration(labelText: 'نوع محتوا'),
              items: const [
                DropdownMenuItem(value: 'lesson', child: Text('متن درس')),
                DropdownMenuItem(value: 'note', child: Text('جزوه')),
                DropdownMenuItem(value: 'question', child: Text('نمونه سؤال')),
              ],
              onChanged: (v) => setDialog(() => type = v ?? type),
            ),
            if (type == 'question')
              DropdownButtonFormField<String>(
                value: term,
                decoration: const InputDecoration(labelText: 'نوبت امتحانی'),
                items: const [
                  DropdownMenuItem(value: 'اول', child: Text('نوبت اول')),
                  DropdownMenuItem(value: 'دوم', child: Text('نوبت دوم')),
                ],
                onChanged: (v) => setDialog(() => term = v ?? term),
              ),
            DropdownButtonFormField<int>(
              value: chapters.any((c) => c.number == chapter) ? chapter : null,
              decoration: const InputDecoration(labelText: 'فصل (اختیاری)'),
              items: [for (final c in chapters) DropdownMenuItem(value: c.number, child: Text('فصل ${c.number}: ${c.title}'))],
              onChanged: (v) => setDialog(() { chapter = v; lessonTitle = null; }),
            ),
            if (chapters.where((c) => c.number == chapter).isNotEmpty &&
                chapters.firstWhere((c) => c.number == chapter).lessons.isNotEmpty)
              DropdownButtonFormField<String>(
                value: chapters.firstWhere((c) => c.number == chapter).lessons.any((l) => l.title == lessonTitle) ? lessonTitle : null,
                decoration: const InputDecoration(labelText: 'درس مشخص (اختیاری)'),
                items: [for (final l in chapters.firstWhere((c) => c.number == chapter).lessons) DropdownMenuItem(value: l.title, child: Text(l.title))],
                onChanged: (v) => setDialog(() => lessonTitle = v),
              ),
            const SizedBox(height: 8),
            TextField(controller: title, textDirection: TextDirection.rtl, decoration: const InputDecoration(labelText: 'عنوان منبع')),
            const SizedBox(height: 8),
            TextField(
              controller: pageNumberController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'شماره صفحه کتاب / جزوه (اختیاری)'),
            ),
            const SizedBox(height: 10),
            TextField(controller: body, textDirection: TextDirection.rtl, minLines: 5, maxLines: 12, decoration: const InputDecoration(labelText: 'توضیحات و متن آموزشی', alignLabelWithHint: true)),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final path = await _copyPageImage();
                if (path != null) setDialog(() { imagePath = path; removeImage = false; });
              },
              icon: const Icon(Icons.image_outlined),
              label: Text(imagePath == null ? 'افزودن عکس صفحه کتاب' : 'تغییر عکس صفحه کتاب'),
            ),
            if (imagePath != null) ...[
              const SizedBox(height: 8),
              ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(File(imagePath!), height: 130, fit: BoxFit.contain)),
              TextButton(onPressed: () => setDialog(() { imagePath = null; removeImage = true; }), child: const Text('حذف تصویر')),
            ],
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final path = await _copyPdfAttachment();
                if (path != null) setDialog(() {
                  attachmentPath = path;
                  attachmentName = path.split(Platform.pathSeparator).last;
                  removeAttachment = false;
                });
              },
              icon: const Icon(Icons.picture_as_pdf_rounded),
              label: Text(attachmentPath == null ? 'افزودن فایل PDF' : 'تغییر فایل PDF'),
            ),
            if (attachmentPath != null) ...[
              Text(attachmentName ?? 'فایل PDF پیوست شده', style: AppTextStyles.caption),
              TextButton(onPressed: () => setDialog(() {
                attachmentPath = null;
                attachmentName = null;
                removeAttachment = true;
              }), child: const Text('حذف فایل PDF')),
            ],
          ]))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
            FilledButton.icon(
              onPressed: () async {
                if (available.isEmpty || title.text.trim().isEmpty || (!allClassesInGradeTrack && selectedClass.trim().isEmpty)) return;
                final item = LearningContent(
                  id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                  subjectId: subjectId,
                  type: type,
                  title: title.text.trim(),
                  body: body.text.trim(),
                  chapterNumber: chapter,
                  pageNumber: int.tryParse(pageNumberController.text.trim()),
                  pageImagePath: removeImage ? null : imagePath,
                  attachmentPath: removeAttachment ? null : attachmentPath,
                  attachmentName: removeAttachment ? null : attachmentName,
                  lessonTitle: lessonTitle,
                  classId: allClassesInGradeTrack ? null : selectedClass.trim(),
                  allClassesInGradeTrack: allClassesInGradeTrack,
                  term: type == 'question' ? term : null,
                  updatedAt: DateTime.now(),
                );
                await ref.read(learningContentProvider.notifier).save(item);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              icon: const Icon(Icons.save_rounded),
              label: const Text('ذخیره'),
            ),
          ],
        );
      }),
    );
    title.dispose();
    body.dispose();
    pageNumberController.dispose();
    classController.dispose();
  }

  Future<void> _delete(LearningContent item) async {
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('حذف منبع؟'),
      content: Text('«${item.title}» حذف شود؟'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
      ],
    ));
    if (yes == true) await ref.read(learningContentProvider.notifier).delete(item.id);
  }
}
