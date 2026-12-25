import 'dart:io';
// ===== Teacher dashboard (VIP 12) =====
// Local demo: lists teacher accounts created by the admin. Selecting one opens
// that teacher's assigned classes and students, with attendance and grade
// entry. In production this is replaced by server-side teacher auth.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/dana_guide.dart';
import '../../data/models/teacher.dart';
import '../../data/models/curriculum.dart';
import 'teacher_scope.dart';
import 'attendance_entry_screen.dart';

class TeacherDashboard extends ConsumerStatefulWidget {
  const TeacherDashboard({super.key});
  @override
  ConsumerState<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends ConsumerState<TeacherDashboard> {
  final _code = TextEditingController();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _username = TextEditingController();
  final _phone = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _firstName.dispose();
    _lastName.dispose();
    _username.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_busy) return;
    if (_code.text.trim().isEmpty ||
        _firstName.text.trim().isEmpty ||
        _lastName.text.trim().isEmpty ||
        _username.text.trim().isEmpty) {
      setState(() => _error = 'کد پرسنلی، نام، نام خانوادگی و نام کاربری را وارد کنید.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      final storage = ref.read(v12StorageProvider);
      final teacher = await storage.authenticateTeacherByPersonnelCode(
        personnelCode: _code.text,
        firstName: _firstName.text,
        lastName: _lastName.text,
        username: _username.text,
        phone: _phone.text,
      );
      if (!mounted) return;
      if (teacher == null || !teacher.isActive) {
        setState(() {
          _error = 'کد پرسنلی یا مشخصات واردشده معتبر نیست؛ با مدیر مدرسه هماهنگ کنید.';
          _busy = false;
        });
        return;
      }
      await ref.read(teachersProvider.notifier).reload();
      if (!mounted) return;
      await ref.read(activeStudentIdProvider.notifier).set(null);
      ref.read(currentTeacherIdProvider.notifier).state = teacher.id;
      await ref.read(roleProvider.notifier).setRole('teacher');
      if (!mounted) return;
      context.go('/teacher/panel?id=${Uri.encodeComponent(teacher.id)}');
    } catch (_) {
      if (mounted) setState(() {
        _error = 'ورود انجام نشد. دوباره تلاش کنید.';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('ورود معلم'),
        leading: IconButton(onPressed: () async { await ref.read(roleProvider.notifier).clear(); if (context.mounted) context.go('/role'); }, icon: const Icon(Icons.arrow_back_rounded)),
      ),
      body: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: GlassCard(padding: const EdgeInsets.all(20), child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.cast_for_education_rounded, color: AppColors.blue, size: 52),
              const SizedBox(height: 12),
              Text('ثبت‌نام و ورود به پنل معلم', style: AppTextStyles.h2, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('کد پرسنلی صادرشده توسط مدیر + نام کاربری اختصاصی؛ برای معلم رمز عبور وجود ندارد.', style: AppTextStyles.caption, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              TextField(controller: _firstName, textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'نام', prefixIcon: Icon(Icons.person_outline))),
              const SizedBox(height: 10),
              TextField(controller: _lastName, textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'نام خانوادگی', prefixIcon: Icon(Icons.person_rounded))),
              const SizedBox(height: 10),
              TextField(controller: _username, textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'نام کاربری دلخواه', prefixIcon: Icon(Icons.alternate_email_rounded))),
              const SizedBox(height: 10),
              TextField(controller: _phone, keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'شماره تماس (اختیاری)', prefixIcon: Icon(Icons.phone_outlined))),
              const SizedBox(height: 10),
              TextField(controller: _code, textInputAction: TextInputAction.done,
                onSubmitted: (_) => _signIn(),
                decoration: const InputDecoration(labelText: 'کد پرسنلی صادرشده توسط مدیر', prefixIcon: Icon(Icons.badge_outlined))),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: AppTextStyles.caption.copyWith(color: AppColors.danger)),
              ],
              const SizedBox(height: 18),
              FilledButton.icon(onPressed: _busy ? null : _signIn,
                icon: const Icon(Icons.login), label: Text(_busy ? 'در حال بررسی...' : 'ثبت‌نام / ورود')),
            ],
          )),
        ),
      )),
    );
  }
}

class TeacherPanelScreen extends ConsumerWidget {
  const TeacherPanelScreen({super.key, required this.teacherId});
  final String teacherId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teachers = ref.watch(teachersProvider);
    final matches = teachers.where((t) => t.id == teacherId);
    final teacher = matches.isEmpty ? null : matches.first;
    if (teacher == null) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('معلم')),
        body: const Center(child: Text('حساب معلم یافت نشد.')),
      );
    }

    final photo = teacher.photoPath.trim();
    final hasPhoto = photo.isNotEmpty && File(photo).existsSync();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(teacher.fullName),
        actions: [
          IconButton(
            tooltip: 'خروج از حساب معلم',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              ref.read(currentTeacherIdProvider.notifier).state = null;
              ref.read(adminAuthedProvider.notifier).state = false;
              await ref.read(roleProvider.notifier).clear();
              if (context.mounted) context.go('/role');
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          const DanaGuide(role: 'teacher', message: 'کلاس‌هایت را انتخاب کن، تکلیف بساز و حضور و غیاب را ثبت کن.'),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  CircleAvatar(
                    radius: 31,
                    backgroundColor: AppColors.purple.withOpacity(.16),
                    backgroundImage: hasPhoto ? FileImage(File(photo)) : null,
                    child: hasPhoto ? null : const Icon(Icons.person_rounded, color: AppColors.purple, size: 30),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(teacher.fullName, style: AppTextStyles.h2),
                      const SizedBox(height: 3),
                      Text(teacher.status, style: AppTextStyles.caption),
                    ],
                  )),
                ]),
                const SizedBox(height: 12),
                _row('درس تدریس', teacher.subject ?? '—'),
                _row('کد پرسنلی', teacher.personnelCode ?? '—'),
                _row('تلفن', teacher.phone ?? '—'),
                _row('کلاس‌ها', teacher.classes.isEmpty ? '—' : teacher.classes.join('، ')),
                _row('پایه‌ها', teacher.grades.isEmpty ? '—' : teacher.grades.join('، ')),
                _row('رشته‌ها', teacher.tracks.isEmpty ? '—' : teacher.tracks.join('، ')),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (teacher.permissions.contains('grades'))
            _moduleCard(context, Icons.grade_rounded, 'ثبت نمره دانش‌آموز',
              'ثبت نمره در کارنامه همان دانش‌آموز', null,
              onTap: () => _recordGrade(context, ref, teacher)),
          if (teacher.permissions.contains('exams'))
            _moduleCard(context, Icons.quiz_rounded, 'برگزاری امتحان',
              'ثبت امتحان در تقویم کلاس‌های اختصاص‌یافته', null,
              onTap: () => _recordExam(context, ref, teacher)),
          if (teacher.permissions.contains('tasks'))
          GlassCard(
            padding: const EdgeInsets.all(14),
            onTap: () => context.push('/manage/tasks'),
            child: Row(children: [
              const Icon(Icons.assignment_add, color: AppColors.blue, size: 28),
              const SizedBox(width: 12),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('مدیریت تکالیف کلاس‌ها', style: TextStyle(fontWeight: FontWeight.w700)),
                SizedBox(height: 3),
                Text('ثبت تکلیف و اطلاع‌رسانی به دانش‌آموزان', style: TextStyle(fontSize: 12)),
              ])),
              const Icon(Icons.chevron_left_rounded),
            ]),
          ),
          const SizedBox(height: 12),
          if (teacher.permissions.contains('curriculum'))
            _moduleCard(context, Icons.menu_book_rounded, 'مدیریت درس‌ها و کتاب‌ها',
              'افزودن و ویرایش درس، فصل و کتاب', '/teacher/curriculum'),
          if (teacher.permissions.contains('resources'))
            _moduleCard(context, Icons.library_books_rounded, 'مدیریت جزوه و منابع',
              'ثبت جزوه و منابع آموزشی برای کلاس‌های مجاز', '/teacher/resources'),
          if (teacher.permissions.contains('videos'))
            _moduleCard(context, Icons.video_library_rounded, 'مدیریت ویدئوها',
              'افزودن و ویرایش ویدئوهای آموزشی', '/teacher/videos'),
          if (teacher.permissions.contains('timetable'))
            _moduleCard(context, Icons.calendar_month_rounded, 'مدیریت برنامه درسی',
              'مدیریت برنامه کلاس‌های اختصاص‌یافته', '/teacher/timetable'),
          const SizedBox(height: 18),
          Text('کلاس‌های شما', style: AppTextStyles.h2),
          const SizedBox(height: 10),
          if (teacher.classes.isEmpty)
            GlassCard(
              padding: const EdgeInsets.all(18),
              child: Text(
                'برای این معلم کلاسی تعیین نشده است.',
                style: AppTextStyles.bodyMuted,
                textAlign: TextAlign.center,
              ),
            )
          else
            ...teacher.classes.map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    onTap: teacher.permissions.contains('attendance')
                        ? () => context.push(
                            '/teacher/attendance?teacher=${teacher.id}&class=${Uri.encodeComponent(c)}',
                          )
                        : null,
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.blue.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(Icons.meeting_room_rounded, color: AppColors.blue),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 3),
                              Text(teacher.permissions.contains('attendance') ? 'ثبت حضور و غیاب' : 'کلاس اختصاص‌یافته', style: AppTextStyles.caption),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }

  Widget _moduleCard(BuildContext context, IconData icon, String title,
      String subtitle, String? route, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        onTap: onTap ?? (route == null ? null : () => context.push(route)),
        child: Row(children: [
          Icon(icon, color: AppColors.blue, size: 27),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(subtitle, style: AppTextStyles.caption),
            ],
          )),
          const Icon(Icons.chevron_left_rounded),
        ]),
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _assignedStudents(
      WidgetRef ref, TeacherAccount teacher) async {
    final profiles = await ref.read(storageProvider).getStudentProfiles();
    return profiles.where((profile) {
      final className = (profile['classroom'] ?? '').toString().trim();
      if (className.isEmpty || !teacher.classes.contains(className)) return false;
      final grade = (profile['grade'] ?? '').toString();
      final track = (profile['track'] ?? '').toString();
      if (!teacherAllowedGrades(teacher).any((g) => g.number.toString() == grade)) return false;
      if (!teacherAllowedTracks(teacher).any((t) => t.id == track)) return false;
      return true;
    }).toList();
  }

  Future<void> _recordGrade(
      BuildContext context, WidgetRef ref, TeacherAccount teacher) async {
    final students = await _assignedStudents(ref, teacher);
    if (students.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('در کلاس‌های اختصاص‌یافته دانش‌آموزی پیدا نشد.')),
      );
      return;
    }
    final title = TextEditingController();
    final score = TextEditingController();
    final maxScore = TextEditingController(text: '20');
    await ref.read(curriculumProvider.notifier).ready;
    final subjects = ref.read(curriculumProvider).where((subject) =>
      teacherAllowedGrades(teacher).contains(subject.grade) &&
      teacherAllowedTracks(teacher).contains(subject.track)).toList();
    if (subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('برای پایه‌ها و رشته‌های مجاز شما هنوز درسی توسط مدیر ثبت نشده است.')),
      );
      return;
    }
    var studentId = students.first['id'].toString();
    var subjectId = subjects.first.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
        backgroundColor: AppColors.panel,
        title: const Text('ثبت نمره'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            value: studentId,
            decoration: const InputDecoration(labelText: 'دانش‌آموز'),
            items: [for (final p in students) DropdownMenuItem(
              value: p['id'].toString(),
              child: Text('${p['firstName'] ?? ''} ${p['lastName'] ?? ''}'),
            )],
            onChanged: (v) => setDialog(() => studentId = v ?? studentId),
          ),
          TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان آزمون یا فعالیت')),
          DropdownButtonFormField<String>(
            value: subjectId,
            decoration: const InputDecoration(labelText: 'درس'),
            items: [for (final s in subjects) DropdownMenuItem(value: s.id, child: Text(s.title))],
            onChanged: (v) => setDialog(() => subjectId = v ?? subjectId),
          ),
          TextField(controller: score, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'نمره کسب‌شده')),
          TextField(controller: maxScore, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'از چند نمره؟')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ثبت نمره')),
        ],
      )),
    );
    final value = double.tryParse(score.text);
    final max = double.tryParse(maxScore.text);
    if (ok == true) {
      if (title.text.trim().isEmpty || value == null || max == null ||
          max <= 0 || value < 0 || value > max) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('عنوان و نمره معتبر را وارد کنید.')),
        );
      } else {
        final storage = ref.read(storageProvider);
        final entries = await storage.getGradeEntriesForStudent(studentId);
        entries.add({
          'id': DateTime.now().microsecondsSinceEpoch.toString(),
          'title': title.text.trim(),
          'subjectId': subjectId,
          'score': value,
          'maxScore': max,
          'date': DateTime.now().toIso8601String(),
          'teacherId': teacher.id,
          'teacherName': teacher.fullName,
          'studentName': '${students.firstWhere((p) => p['id'].toString() == studentId)['firstName'] ?? ''} ${students.firstWhere((p) => p['id'].toString() == studentId)['lastName'] ?? ''}',
          'classroom': students.firstWhere((p) => p['id'].toString() == studentId)['classroom'],
        });
        await storage.saveGradeEntriesForStudent(studentId, entries);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('نمره در کارنامه دانش‌آموز ثبت شد.')),
        );
      }
    }
    title.dispose(); score.dispose(); maxScore.dispose();
  }

  Future<void> _recordExam(
      BuildContext context, WidgetRef ref, TeacherAccount teacher) async {
    final students = await _assignedStudents(ref, teacher);
    if (students.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('در کلاس‌های اختصاص‌یافته دانش‌آموزی پیدا نشد.')),
      );
      return;
    }
    final title = TextEditingController();
    final note = TextEditingController();
    await ref.read(curriculumProvider.notifier).ready;
    final subjects = ref.read(curriculumProvider).where((subject) =>
      teacherAllowedGrades(teacher).contains(subject.grade) &&
      teacherAllowedTracks(teacher).contains(subject.track)).toList();
    if (subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('برای پایه‌ها و رشته‌های مجاز شما هنوز درسی توسط مدیر ثبت نشده است.')),
      );
      return;
    }
    var subjectId = subjects.first.id;
    var date = DateTime.now().add(const Duration(days: 1));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
        backgroundColor: AppColors.panel,
        title: const Text('ثبت امتحان برای کلاس‌ها'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان امتحان')),
          DropdownButtonFormField<String>(
            value: subjectId,
            decoration: const InputDecoration(labelText: 'درس'),
            items: [for (final s in subjects) DropdownMenuItem(value: s.id, child: Text(s.title))],
            onChanged: (v) => setDialog(() => subjectId = v ?? subjectId),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تاریخ امتحان'),
            subtitle: Text('${date.year}/${date.month}/${date.day}'),
            trailing: const Icon(Icons.date_range),
            onTap: () async {
              final picked = await showDatePicker(
                context: ctx, initialDate: date,
                firstDate: DateTime.now().subtract(const Duration(days: 365)),
                lastDate: DateTime.now().add(const Duration(days: 730)),
              );
              if (picked != null) setDialog(() => date = picked);
            },
          ),
          TextField(controller: note, decoration: const InputDecoration(labelText: 'توضیحات (اختیاری)')),
          Text('برای ${students.length} دانش‌آموز از کلاس‌های اختصاص‌یافته ثبت می‌شود.',
            style: AppTextStyles.caption),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ثبت امتحان')),
        ],
      )),
    );
    if (ok == true && title.text.trim().isNotEmpty) {
      final storage = ref.read(storageProvider);
      final examId = DateTime.now().microsecondsSinceEpoch.toString();
      for (final student in students) {
        final id = student['id'].toString();
        final entries = await storage.getExamCalendarEntriesForStudent(id);
        entries.add({
          'id': examId,
          'title': title.text.trim(),
          'subjectId': subjectId,
          'date': date.toIso8601String(),
          'note': note.text.trim(),
          'teacherId': teacher.id,
          'teacherName': teacher.fullName,
          'classroom': student['classroom'],
        });
        await storage.saveExamCalendarEntriesForStudent(id, entries);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('امتحان در تقویم دانش‌آموزان کلاس‌های شما ثبت شد.')),
      );
    }
    title.dispose(); note.dispose();
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: ', style: AppTextStyles.caption),
          Expanded(child: Text(value, style: AppTextStyles.bodyMuted)),
        ],
      ),
    );
  }
}
