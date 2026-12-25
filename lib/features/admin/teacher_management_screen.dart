import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../data/models/teacher.dart';
import '../../data/models/curriculum.dart';
import '../teacher/teacher_scope.dart';

const _teacherPermissionLabels = <String, String>{
  'tasks': 'ثبت و مدیریت تکالیف',
  'attendance': 'ثبت حضور و غیاب',
  'grades': 'ثبت نمرات دانش‌آموزان',
  'exams': 'برگزاری و ثبت امتحان',
  'curriculum': 'مدیریت درس‌ها و فصل‌ها',
  'resources': 'مدیریت جزوه و منابع',
  'videos': 'مدیریت ویدئوها',
  'timetable': 'مدیریت برنامه درسی',
};

class TeacherManagementScreen extends ConsumerStatefulWidget {
  const TeacherManagementScreen({super.key});
  @override
  ConsumerState<TeacherManagementScreen> createState() =>
      _TeacherManagementScreenState();
}

class _TeacherManagementScreenState
    extends ConsumerState<TeacherManagementScreen> {
  @override
  Widget build(BuildContext context) {
    final teachers = ref.watch(teachersProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('پرونده و مدیریت معلمان')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createInvite,
        backgroundColor: AppColors.purple,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('دعوت معلم جدید'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              const Icon(Icons.badge_rounded, color: AppColors.blue, size: 30),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('پرونده پرسنلی معلمان', style: AppTextStyles.h2),
                  const SizedBox(height: 4),
                  Text('کد اختصاصی، کلاس‌ها، سطح دسترسی و سوابق هر معلم را مدیریت کنید.',
                    style: AppTextStyles.caption),
                ],
              )),
              Text('${teachers.length}', style: AppTextStyles.h2.copyWith(color: AppColors.blue)),
            ]),
          ),
          const SizedBox(height: 14),
          if (teachers.isEmpty)
            const GlassCard(
              padding: EdgeInsets.all(18),
              child: Text('هنوز دعوت‌نامه‌ای صادر نشده است.'),
            )
          else
            ...teachers.map(_teacherCard),
        ],
      ),
    );
  }

  Widget _teacherCard(TeacherAccount teacher) {
    final photo = teacher.photoPath.trim();
    final hasPhoto = photo.isNotEmpty && File(photo).existsSync();
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GlassCard(
        onTap: () => _showDetails(teacher),
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          CircleAvatar(
            radius: 27,
            backgroundColor: AppColors.purple.withOpacity(.16),
            backgroundImage: hasPhoto ? FileImage(File(photo)) : null,
            child: hasPhoto ? null : const Icon(Icons.person_rounded, color: AppColors.purple, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(teacher.fullName.isEmpty ? 'دعوت‌نامه معلم' : teacher.fullName,
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text('کد پرسنلی: ${teacher.personnelCode ?? '—'}',
                style: AppTextStyles.caption),
              Text('نام کاربری: ${teacher.username.isEmpty ? 'هنوز ثبت نشده' : teacher.username}',
                style: AppTextStyles.caption),
              const SizedBox(height: 4),
              Text('${teacher.subject ?? 'درس تعیین نشده'} • ${teacher.classes.length} کلاس',
                style: AppTextStyles.caption),
            ],
          )),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: teacher.isActive
                  ? AppColors.success.withOpacity(.14)
                  : AppColors.warning.withOpacity(.14),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(teacher.status, style: AppTextStyles.caption.copyWith(
              color: teacher.isActive ? AppColors.success : AppColors.warning)),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') _editTeacher(teacher);
              if (value == 'details') _showDetails(teacher);
              if (value == 'photo') _setPhoto(teacher);
              if (value == 'toggle') _toggleStatus(teacher);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'details', child: Text('مشاهده پرونده')),
              PopupMenuItem(value: 'edit', child: Text('ویرایش اطلاعات و دسترسی')),
              PopupMenuItem(value: 'photo', child: Text('تغییر تصویر معلم')),
              PopupMenuItem(value: 'toggle', child: Text('فعال / غیرفعال کردن')),
            ],
          ),
        ]),
      ),
    );
  }

  Future<void> _createInvite() async {
    final code = TextEditingController();
    final firstName = TextEditingController();
    final lastName = TextEditingController();
    final phone = TextEditingController();
    final subject = TextEditingController();
    final classes = TextEditingController();
    final grades = TextEditingController();
    final tracks = TextEditingController();
    final permissions = <String>{'tasks', 'attendance'};
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) =>
        AlertDialog(
          backgroundColor: AppColors.panel,
          title: const Text('صدور کد پرسنلی اختصاصی'),
          content: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: firstName, decoration: const InputDecoration(
                labelText: 'نام معلم *')),
              TextField(controller: lastName, decoration: const InputDecoration(
                labelText: 'نام خانوادگی معلم *')),
              TextField(controller: phone, keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'شماره تماس (اختیاری)')),
              TextField(controller: code, decoration: const InputDecoration(
                labelText: 'کد پرسنلی یکتا *')),
              TextField(controller: subject, decoration: const InputDecoration(
                labelText: 'درس تخصصی')),
              TextField(controller: grades, decoration: const InputDecoration(
                labelText: 'پایه‌های مجاز (مثلاً 10, 11)')),
              TextField(controller: tracks, decoration: const InputDecoration(
                labelText: 'رشته‌های مجاز (experimental, math, humanities)')),
              TextField(controller: classes, decoration: const InputDecoration(
                labelText: 'کلاس‌های مجاز (با ویرگول جدا کنید)')),
              const SizedBox(height: 12),
              Align(alignment: Alignment.centerRight,
                child: Text('دسترسی‌های این معلم', style: AppTextStyles.body)),
              ..._teacherPermissionLabels.entries.map((entry) =>
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.value, style: AppTextStyles.caption),
                  value: permissions.contains(entry.key),
                  onChanged: (value) => setDialog(() {
                    if (value == true) { permissions.add(entry.key); }
                    else { permissions.remove(entry.key); }
                  }),
                )),
            ],
          )),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('صدور دعوت‌نامه')),
          ],
        ),
      ),
    );
    if (result == true) {
      try {
        await ref.read(teachersProvider.notifier).createInvite(
          personnelCode: code.text,
          firstName: firstName.text,
          lastName: lastName.text,
          phone: phone.text,
          subject: subject.text,
          grades: _split(grades.text),
          tracks: _split(tracks.text),
          classes: _split(classes.text),
          permissions: permissions.toList(),
        );
        _message('کد پرسنلی صادر شد. آن را فقط به معلم مربوط تحویل دهید.');
      } catch (e) {
        _message(e.toString().replaceFirst('Bad state: ', ''));
      }
    }
    code.dispose(); firstName.dispose(); lastName.dispose(); phone.dispose();
    subject.dispose(); classes.dispose(); grades.dispose(); tracks.dispose();
  }

  Future<void> _editTeacher(TeacherAccount teacher) async {
    final first = TextEditingController(text: teacher.name);
    final last = TextEditingController(text: teacher.lastName);
    final phone = TextEditingController(text: teacher.phone ?? '');
    final personnel = TextEditingController(text: teacher.personnelCode ?? '');
    final subject = TextEditingController(text: teacher.subject ?? '');
    final classes = TextEditingController(text: teacher.classes.join(', '));
    final grades = TextEditingController(text: teacher.grades.join(', '));
    final tracks = TextEditingController(text: teacher.tracks.join(', '));
    final permissions = {...teacher.permissions};
    var active = teacher.status != 'غیرفعال';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) =>
        AlertDialog(
          backgroundColor: AppColors.panel,
          title: Text('ویرایش پرونده ${teacher.fullName.isEmpty ? 'معلم' : teacher.fullName}'),
          content: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: first, decoration: const InputDecoration(labelText: 'نام')),
              TextField(controller: last, decoration: const InputDecoration(labelText: 'نام خانوادگی')),
              TextField(controller: phone, keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'شماره تماس (اختیاری)')),
              TextField(controller: personnel,
                decoration: const InputDecoration(labelText: 'کد پرسنلی اختصاصی')),
              TextField(controller: subject, decoration: const InputDecoration(labelText: 'درس')),
              TextField(controller: grades, decoration: const InputDecoration(labelText: 'پایه‌ها (10, 11, 12)')),
              TextField(controller: tracks, decoration: const InputDecoration(labelText: 'رشته‌ها (experimental, math, humanities)')),
              TextField(controller: classes, decoration: const InputDecoration(labelText: 'کلاس‌ها')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('حساب فعال باشد'),
                value: active,
                onChanged: (v) => setDialog(() => active = v),
              ),
              Align(alignment: Alignment.centerRight,
                child: Text('سطح دسترسی', style: AppTextStyles.body)),
              ..._teacherPermissionLabels.entries.map((entry) =>
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.value, style: AppTextStyles.caption),
                  value: permissions.contains(entry.key),
                  onChanged: (value) => setDialog(() {
                    if (value == true) { permissions.add(entry.key); }
                    else { permissions.remove(entry.key); }
                  }),
                )),
            ],
          )),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ذخیره تغییرات')),
          ],
        ),
      ),
    );
    if (ok == true) {
      final updated = teacher.copyWith(
        name: first.text.trim(),
        lastName: last.text.trim(),
        phone: phone.text.trim().isEmpty ? null : phone.text.trim(),
        personnelCode: personnel.text.trim().isEmpty ? teacher.personnelCode : personnel.text.trim(),
        subject: subject.text.trim().isEmpty ? null : subject.text.trim(),
        classes: _split(classes.text),
        grades: _split(grades.text),
        tracks: _split(tracks.text),
        permissions: permissions.toList(),
        status: teacher.isPending ? 'در انتظار ثبت‌نام' : (active ? 'فعال' : 'غیرفعال'),
      );
      try {
        await ref.read(teachersProvider.notifier).update(updated);
        _message('پرونده معلم به‌روزرسانی شد.');
      } catch (e) {
        _message(e.toString().replaceFirst('Bad state: ', ''));
      }
    }
    first.dispose(); last.dispose(); phone.dispose(); personnel.dispose(); subject.dispose();
    classes.dispose(); grades.dispose(); tracks.dispose();
  }

  Future<void> _setPhoto(TeacherAccount teacher) async {
    final picked = await FilePicker.platform.pickFiles(type: FileType.image);
    if (picked == null || picked.files.single.path == null) return;
    final directory = await getApplicationDocumentsDirectory();
    final folder = Directory('${directory.path}/daneshyar_teacher_photos');
    await folder.create(recursive: true);
    final source = File(picked.files.single.path!);
    final safeName = picked.files.single.name.replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final target = File('${folder.path}/${DateTime.now().microsecondsSinceEpoch}_$safeName');
    await source.copy(target.path);
    await ref.read(teachersProvider.notifier).update(
      teacher.copyWith(photoPath: target.path));
    _message('تصویر معلم ذخیره شد.');
  }

  Future<void> _toggleStatus(TeacherAccount teacher) async {
    final next = teacher.isActive ? 'غیرفعال' : 'فعال';
    await ref.read(teachersProvider.notifier).update(teacher.copyWith(status: next));
    _message('وضعیت حساب به «$next» تغییر کرد.');
  }

  Future<void> _showDetails(TeacherAccount teacher) async {
    final profiles = await ref.read(storageProvider).getStudentProfiles();
    final classNames = teacher.classes.toSet();
    final students = profiles.where((p) =>
      classNames.contains((p['classroom'] ?? '').toString()) &&
      teacherAllowedGrades(teacher).any((g) => g.number.toString() == (p['grade'] ?? '').toString()) &&
      teacherAllowedTracks(teacher).any((t) => t.id == (p['track'] ?? '').toString())).toList();
    final allAttendance = await ref.read(v12StorageProvider).readAttendance();
    final attendance = allAttendance
        .where((r) => r.teacherId == teacher.id).toList();
    final gradeRows = <Map<String, dynamic>>[];
    final examRows = <Map<String, dynamic>>[];
    final storage = ref.read(storageProvider);
    for (final student in students) {
      final studentId = student['id'].toString();
      final grades = await storage.getGradeEntriesForStudent(studentId);
      final exams = await storage.getExamCalendarEntriesForStudent(studentId);
      gradeRows.addAll(grades.where((row) => row['teacherId'] == teacher.id));
      examRows.addAll(exams.where((row) => row['teacherId'] == teacher.id));
    }
    final uniqueExams = <String, Map<String, dynamic>>{};
    for (final exam in examRows) {
      uniqueExams[(exam['id'] ?? exam['title'] ?? '').toString()] = exam;
    }
    final teacherExams = uniqueExams.values.toList();
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(child: Padding(
        padding: const EdgeInsets.all(18),
        child: ListView(shrinkWrap: true, children: [
          Row(children: [
            const Icon(Icons.assignment_ind_rounded, color: AppColors.blue, size: 28),
            const SizedBox(width: 10),
            Expanded(child: Text(teacher.fullName.isEmpty ? 'پرونده معلم' : teacher.fullName,
              style: AppTextStyles.h2)),
          ]),
          const SizedBox(height: 14),
          _detail('کد پرسنلی', teacher.personnelCode ?? '—'),
          _detail('شماره تماس', teacher.phone ?? 'ثبت نشده'),
          _detail('درس تخصصی', teacher.subject ?? '—'),
          _detail('پایه‌ها', teacher.grades.isEmpty ? '—' : teacher.grades.join('، ')),
          _detail('رشته‌ها', teacher.tracks.isEmpty ? '—' : teacher.tracks.join('، ')),
          _detail('کلاس‌ها', teacher.classes.isEmpty ? '—' : teacher.classes.join('، ')),
          _detail('نمره‌های ثبت‌شده', '${gradeRows.length}'),
          _detail('امتحان‌های برگزارشده / برنامه‌ریزی‌شده', '${teacherExams.length}'),
          const Divider(height: 22),
          Row(children: [
            _stat('کلاس‌ها', teacher.classes.length),
            _stat('دانش‌آموزان', students.length),
            _stat('حضور و غیاب', attendance.length),
          ]),
          const SizedBox(height: 14),
          Text('دانش‌آموزان کلاس‌های معلم', style: AppTextStyles.body),
          const SizedBox(height: 6),
          if (students.isEmpty)
            Text('دانش‌آموزی با کلاس‌های اختصاص‌یافته پیدا نشد.', style: AppTextStyles.caption)
          else
            ...students.map((p) => ListTile(
              dense: true,
              leading: const Icon(Icons.school_outlined, color: AppColors.blue),
              title: Text('${p['firstName'] ?? ''} ${p['lastName'] ?? ''}'),
              subtitle: Text('${p['classroom'] ?? 'بدون کلاس'} • پایه ${p['grade'] ?? '—'}'),
            )),
          const SizedBox(height: 14),
          Text('آخرین نمره‌های ثبت‌شده', style: AppTextStyles.body),
          const SizedBox(height: 6),
          if (gradeRows.isEmpty)
            Text('هنوز نمره‌ای توسط این معلم ثبت نشده است.', style: AppTextStyles.caption)
          else
            ...gradeRows.reversed.take(5).map((row) => ListTile(
              dense: true,
              leading: const Icon(Icons.grade_rounded, color: AppColors.blue),
              title: Text((row['title'] ?? 'بدون عنوان').toString()),
              subtitle: Text('دانش‌آموز: ${row['studentName'] ?? '—'} • کلاس: ${row['classroom'] ?? '—'}'),
              trailing: Text('${row['score'] ?? '—'} / ${row['maxScore'] ?? '20'}'),
            )),
          const SizedBox(height: 12),
          Text('امتحان‌های ثبت‌شده توسط معلم', style: AppTextStyles.body),
          const SizedBox(height: 6),
          if (teacherExams.isEmpty)
            Text('هنوز امتحانی توسط این معلم ثبت نشده است.', style: AppTextStyles.caption)
          else
            ...teacherExams.reversed.take(5).map((row) => ListTile(
              dense: true,
              leading: const Icon(Icons.quiz_rounded, color: AppColors.purple),
              title: Text((row['title'] ?? 'بدون عنوان').toString()),
              subtitle: Text('کلاس: ${row['classroom'] ?? '—'} • ${row['date'] ?? ''}'),
            )),
        ]),
      )),
    );
  }

  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(children: [
      SizedBox(width: 105, child: Text(label, style: AppTextStyles.caption)),
      Expanded(child: Text(value, style: AppTextStyles.bodyMuted)),
    ]),
  );

  Widget _stat(String label, int value) => Expanded(child: Container(
    margin: const EdgeInsets.symmetric(horizontal: 3),
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 5),
    decoration: BoxDecoration(
      color: AppColors.bgAlt, borderRadius: BorderRadius.circular(12)),
    child: Column(children: [
      Text('$value', style: AppTextStyles.h2.copyWith(color: AppColors.blue)),
      Text(label, style: AppTextStyles.caption, textAlign: TextAlign.center),
    ]),
  ));

  List<String> _split(String value) => value.replaceAll('،', ',').split(',')
      .map((item) => item.trim()).where((item) => item.isNotEmpty).toSet().toList();

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }
}
