
// Independent offline modules for teacher directory and attendance.
// Data is stored under separate versioned keys; no shared generic record list.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_button.dart';
import '../../services/school_management_storage_service.dart';
import '../../services/audit_log_service.dart';

final _schoolStorage = SchoolManagementStorageService();
final _auditLog = AuditLogService();

String _dateLabel(String value) {
  final d = DateTime.tryParse(value);
  if (d == null) return value;
  return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
}

class TeacherManagementScreen extends ConsumerStatefulWidget {
  const TeacherManagementScreen({super.key});
  @override
  ConsumerState<TeacherManagementScreen> createState() => _TeacherManagementScreenState();
}

class _TeacherManagementScreenState extends ConsumerState<TeacherManagementScreen> {
  List<Map<String, dynamic>> teachers = [];
  List<Map<String, dynamic>> attendance = [];
  bool loading = true;

  bool get canEdit => const {
    'school_manager',
    'organization_manager',
    'admin',
    'deputy'
  }.contains(ref.read(roleProvider));

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await _schoolStorage.migrateLegacyDataIfNeeded();
      final loadedTeachers = await _schoolStorage.readTeachers();
      final loadedAttendance = await _schoolStorage.readAttendance();
      if (!mounted) return;
      setState(() {
        teachers = loadedTeachers;
        attendance = loadedAttendance;
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('بارگذاری اطلاعات معلمان ناموفق بود: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<bool> _save() async {
    try {
      await _schoolStorage.saveTeachers(teachers);
      if (mounted) setState(() {});
      return true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ذخیره معلم انجام نشد: $error')),
        );
      }
      return false;
    }
  }

  Future<void> _editTeacher({Map<String, dynamic>? row}) async {
    final name = TextEditingController(
      text: row?['name']?.toString() ?? ''
    );
    final subject = TextEditingController(
      text: row?['subject']?.toString() ?? ''
    );
    final classes = TextEditingController(
      text: row?['classes']?.toString() ?? ''
    );
    final phone = TextEditingController(
      text: row?['phone']?.toString() ?? ''
    );

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          18, 20, 18,
          MediaQuery.of(ctx).viewInsets.bottom + 22
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                row == null ? 'افزودن معلم' : 'ویرایش معلم',
                style: AppTextStyles.h2,
              ),
              const SizedBox(height: 14),
              _editField(name, 'نام و نام خانوادگی *'),
              _editField(subject, 'درس / تخصص *'),
              _editField(classes, 'کلاس‌های اختصاص‌یافته (با ویرگول جدا کن) *'),
              _editField(phone, 'شماره تماس یا توضیحات (اختیاری)'),
              const SizedBox(height: 8),

              // Fixed: validate required fields before closing the form.
              GlassButton(
                label: 'ذخیره اطلاعات معلم',
                icon: Icons.save_rounded,
                onPressed: () {
                  if (name.text.trim().isEmpty ||
                      subject.text.trim().isEmpty ||
                      classes.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'لطفاً نام معلم، درس و کلاس‌های اختصاص‌یافته را تکمیل کنید.',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    return;
                  }

                  Navigator.pop(ctx, true);
                },
              ),
            ],
          ),
        ),
      ),
    );

    if (ok == true &&
        name.text.trim().isNotEmpty &&
        subject.text.trim().isNotEmpty &&
        classes.text.trim().isNotEmpty) {
      final item = {
        'id': row?['id'] ?? DateTime.now().microsecondsSinceEpoch.toString(),
        'name': name.text.trim(),
        'subject': subject.text.trim(),
        'classes': classes.text.trim(),
        'phone': phone.text.trim(),
      };

      final duplicate = teachers.any((teacher) {
        if (row != null && teacher['id'].toString() == row['id'].toString()) {
          return false;
        }
        return teacher['name'].toString().trim().toLowerCase() ==
                item['name'].toString().trim().toLowerCase() &&
            teacher['subject'].toString().trim().toLowerCase() ==
                item['subject'].toString().trim().toLowerCase();
      });

      if (duplicate) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('معلمی با همین نام و درس قبلاً ثبت شده است.')),
          );
        }
      } else {
        final previous = List<Map<String, dynamic>>.from(teachers);
        if (row == null) {
          teachers.insert(0, item);
        } else {
          final i = teachers.indexWhere(
            (teacher) => teacher['id'].toString() == row['id'].toString(),
          );
          if (i >= 0) teachers[i] = item;
        }

        final saved = await _save();
        if (!saved) {
          teachers = previous;
          if (mounted) setState(() {});
        } else {
          await _auditLog.record(
            action: row == null ? 'create' : 'update',
            entity: 'teacher',
            recordId: item['id'].toString(),
            actorRole: ref.read(roleProvider) ?? '',
            actorName: ref.read(displayNameProvider),
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(row == null ? 'معلم با موفقیت ثبت شد.' : 'اطلاعات معلم ویرایش شد.')),
            );
          }
        }
      }
    }

    name.dispose();
    subject.dispose();
    classes.dispose();
    phone.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final absences = <String, List<Map<String, dynamic>>>{};

    for (final a in attendance.where(
      (e) => e['status'] == 'غایب' || e['status'] == 'موجه'
    )) {
      final id = (a['teacherId'] ?? '').toString();
      absences.putIfAbsent(id, () => []).add(a);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('مدیریت معلمان')),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              onPressed: () => _editTeacher(),
              backgroundColor: AppColors.purple,
              foregroundColor: AppColors.bg,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('افزودن معلم'),
            )
          : null,
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cast_for_education_rounded,
                        color: AppColors.blue,
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'فهرست مستقل معلمان، درس‌ها و کلاس‌های اختصاص‌یافته',
                          style: AppTextStyles.bodyMuted,
                        ),
                      ),
                      Text(
                        '${teachers.length} معلم',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (teachers.isEmpty)
                  GlassCard(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      canEdit
                          ? 'هنوز معلمی ثبت نشده است. از دکمه افزودن معلم استفاده کن.'
                          : 'هنوز اطلاعات معلمی ثبت نشده است.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMuted,
                    ),
                  ),
                if (teachers.isNotEmpty)
                  GlassCard(
                    padding: const EdgeInsets.all(8),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('نام معلم')),
                          DataColumn(label: Text('درس')),
                          DataColumn(label: Text('کلاس‌ها')),
                          DataColumn(label: Text('غیبت')),
                        ],
                        rows: teachers.map((t) {
                          final count =
                              absences[(t['id'] ?? '').toString()]?.length ?? 0;
                          return DataRow(
                            cells: [
                              DataCell(Text(t['name'].toString())),
                              DataCell(Text(t['subject'].toString())),
                              DataCell(Text(t['classes'].toString())),
                              DataCell(
                                Text(
                                  '$count',
                                  style: TextStyle(
                                    color: count > 0
                                        ? AppColors.warning
                                        : AppColors.success,
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ...teachers.map((t) {
                  final rows =
                      absences[(t['id'] ?? '').toString()] ?? [];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.person_pin_rounded,
                                color: AppColors.purple,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  t['name'].toString(),
                                  style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (canEdit)
                                PopupMenuButton<String>(
                                  onSelected: (v) async {
                                    if (v == 'edit') {
                                      await _editTeacher(row: t);
                                    } else {
                                      final previous = List<Map<String, dynamic>>.from(teachers);
                                      teachers.removeWhere((teacher) =>
                                          teacher['id'].toString() == t['id'].toString());
                                      if (!await _save()) {
                                        teachers = previous;
                                        if (mounted) setState(() {});
                                      } else {
                                        await _auditLog.record(
                                          action: 'delete',
                                          entity: 'teacher',
                                          recordId: (t['id'] ?? '').toString(),
                                          actorRole: ref.read(roleProvider) ?? '',
                                          actorName: ref.read(displayNameProvider),
                                        );
                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('معلم حذف شد. سوابق حضور و غیاب حفظ شدند.')),
                                          );
                                        }
                                      }
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('ویرایش'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('حذف'),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'درس: ${t['subject']}  •  کلاس‌ها: ${t['classes']}',
                            style: AppTextStyles.caption,
                          ),
                          if ((t['phone'] ?? '').toString().isNotEmpty)
                            Text(
                              'اطلاعات تماس: ${t['phone']}',
                              style: AppTextStyles.caption,
                            ),
                          const Divider(height: 18),
                          Row(
                            children: [
                              const Icon(
                                Icons.event_busy_rounded,
                                color: AppColors.warning,
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'غیبت‌های ثبت‌شده: ${rows.length}',
                                style: AppTextStyles.body.copyWith(
                                  color: AppColors.warning,
                                ),
                              ),
                            ],
                          ),
                          if (rows.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            ...rows.map((a) => Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                '• ${a['student']} — ${a['class']} — ${_dateLabel((a['date'] ?? '').toString())} — ${a['status']}',
                                style: AppTextStyles.caption,
                              ),
                            )),
                          ],
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}

class AttendanceManagementScreen extends ConsumerStatefulWidget {
  const AttendanceManagementScreen({super.key});

  @override
  ConsumerState<AttendanceManagementScreen> createState() =>
      _AttendanceManagementScreenState();
}

class _AttendanceManagementScreenState
    extends ConsumerState<AttendanceManagementScreen> {
  List<Map<String, dynamic>> teachers = [];
  List<Map<String, dynamic>> rows = [];
  String parentChildName = '';
  bool loading = true;

  String get role => ref.read(roleProvider) ?? 'student';

  bool get canEdit =>
      role == 'school_manager' ||
      role == 'organization_manager' ||
      role == 'admin' ||
      role == 'deputy' ||
      role == 'teacher';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await _schoolStorage.migrateLegacyDataIfNeeded();
      final loadedTeachers = await _schoolStorage.readTeachers();
      final loadedRows = await _schoolStorage.readAttendance();
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        teachers = loadedTeachers;
        rows = loadedRows;
        parentChildName = prefs.getString('v8_parent_child_name') ?? '';
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('بارگذاری حضور و غیاب ناموفق بود: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<bool> _save() async {
    try {
      await _schoolStorage.saveAttendance(rows);
      if (mounted) setState(() {});
      return true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ذخیره حضور و غیاب انجام نشد: $error')),
        );
      }
      return false;
    }
  }

  Future<void> _addAttendance() async {
    final currentTeacherName = ref.read(displayNameProvider).trim();
    final availableTeachers = role == 'teacher'
        ? teachers.where((teacher) =>
            (teacher['name'] ?? '').toString().trim().toLowerCase() ==
            currentTeacherName.toLowerCase()).toList()
        : List<Map<String, dynamic>>.from(teachers);

    if (availableTeachers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(role == 'teacher'
              ? 'پرونده معلمی مطابق نام حساب شما پیدا نشد. با مدیر مدرسه هماهنگ کنید.'
              : 'ابتدا باید در بخش مدیریت معلمان، معلم و کلاس ثبت شود.'),
        ),
      );
      return;
    }

    final student = TextEditingController();
    final session = TextEditingController();
    String teacherId = (availableTeachers.first['id'] ?? '').toString();
    List<String> classOptions = _classesFor(availableTeachers.first);
    String className = classOptions.isEmpty ? '' : classOptions.first;
    String status = 'حاضر';
    final date = DateTime.now();

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            18, 18, 18,
            MediaQuery.of(ctx).viewInsets.bottom + 22,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('ثبت حضور و غیاب', style: AppTextStyles.h2),
                const SizedBox(height: 12),
                _editField(student, 'نام دانش‌آموز *'),
                DropdownButtonFormField<String>(
                  value: teacherId.isEmpty ? null : teacherId,
                  decoration: const InputDecoration(labelText: 'معلم'),
                  items: availableTeachers.map((teacher) {
                    final id = (teacher['id'] ?? '').toString();
                    return DropdownMenuItem<String>(
                      value: id,
                      child: Text('${teacher['name'] ?? 'بدون نام'} • ${teacher['subject'] ?? ''}'),
                    );
                  }).where((item) => item.value != null && item.value!.isNotEmpty).toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setSheet(() {
                      teacherId = value;
                      final selected = availableTeachers.firstWhere(
                        (teacher) => (teacher['id'] ?? '').toString() == value,
                        orElse: () => <String, dynamic>{},
                      );
                      classOptions = _classesFor(selected);
                      className = classOptions.isEmpty ? '' : classOptions.first;
                    });
                  },
                ),
                const SizedBox(height: 10),
                if (classOptions.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: classOptions.contains(className) ? className : null,
                    decoration: const InputDecoration(labelText: 'کلاس'),
                    items: classOptions.map((classValue) => DropdownMenuItem(
                      value: classValue,
                      child: Text(classValue),
                    )).toList(),
                    onChanged: (value) => setSheet(() => className = value ?? ''),
                  )
                else
                  const Text('برای این معلم کلاسی تعریف نشده است.'),
                const SizedBox(height: 10),
                _editField(session, 'زنگ / ساعت کلاس (اختیاری)'),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(labelText: 'وضعیت'),
                  items: const [
                    DropdownMenuItem(value: 'حاضر', child: Text('حاضر')),
                    DropdownMenuItem(value: 'غایب', child: Text('غایب')),
                    DropdownMenuItem(value: 'با تأخیر', child: Text('با تأخیر')),
                    DropdownMenuItem(value: 'موجه', child: Text('غیبت موجه')),
                  ],
                  onChanged: (value) => setSheet(() => status = value ?? 'حاضر'),
                ),
                const SizedBox(height: 14),
                GlassButton(
                  label: 'ثبت رکورد حضور و غیاب',
                  icon: Icons.fact_check_rounded,
                  onPressed: () {
                    if (student.text.trim().isEmpty || className.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('نام دانش‌آموز و کلاس را تکمیل کنید.')),
                      );
                      return;
                    }
                    Navigator.pop(ctx, true);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (ok == true) {
      final teacherMatches = availableTeachers.where(
        (teacher) => (teacher['id'] ?? '').toString() == teacherId,
      );
      if (teacherMatches.isEmpty || student.text.trim().isEmpty || className.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('اطلاعات حضور و غیاب معتبر نیست. دوباره تلاش کنید.')),
          );
        }
      } else {
        final teacher = teacherMatches.first;
        final sameDay = DateTime(date.year, date.month, date.day);
        final duplicate = rows.any((row) {
          final savedDate = DateTime.tryParse((row['date'] ?? '').toString());
          if (savedDate == null) return false;
          final savedDay = DateTime(savedDate.year, savedDate.month, savedDate.day);
          return (row['student'] ?? '').toString().trim().toLowerCase() == student.text.trim().toLowerCase() &&
              (row['class'] ?? '').toString().trim() == className.trim() &&
              (row['teacherId'] ?? '').toString() == teacherId &&
              savedDay == sameDay &&
              (row['session'] ?? '').toString().trim() == session.text.trim();
        });
        if (duplicate) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('برای این دانش‌آموز، کلاس، معلم و زنگ در همین روز رکوردی ثبت شده است.')),
            );
          }
        } else {
          final prefs = await SharedPreferences.getInstance();
          final activeAcademicYearId = prefs.getString('daneshyar_v10_active_academic_year_id');
          final previous = List<Map<String, dynamic>>.from(rows);
          rows.insert(0, {
          'id': DateTime.now().microsecondsSinceEpoch.toString(),
          'student': student.text.trim(),
          'class': className.trim(),
          'teacherId': teacherId,
          'teacherName': teacher['name'],
          'subject': teacher['subject'],
          'session': session.text.trim(),
          'status': status,
          'date': date.toIso8601String(),
          'academicYearId': activeAcademicYearId,
        });
        final saved = await _save();
          if (!saved) {
            rows = previous;
            if (mounted) setState(() {});
          } else {
            await _auditLog.record(
              action: 'create',
              entity: 'attendance',
              recordId: rows.first['id'].toString(),
              actorRole: role,
              actorName: ref.read(displayNameProvider),
            );
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('حضور و غیاب با موفقیت ثبت شد.')),
              );
            }
          }
        }
      }
    }

    student.dispose();
    session.dispose();
  }

  List<String> _classesFor(Map<String, dynamic> teacher) {
    final raw = (teacher['classes'] ?? '').toString();
    return raw
        .split(',')
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isStudent = role == 'student' || role == 'parent';
    final studentName = role == 'parent' && parentChildName.isNotEmpty
        ? parentChildName
        : ref.watch(displayNameProvider);

    final currentTeacherName = ref.watch(displayNameProvider).trim();
    final shown = isStudent
        ? rows.where((r) => r['student'].toString() == studentName).toList()
        : role == 'teacher'
            ? rows.where((r) => (r['teacherName'] ?? '').toString().trim().toLowerCase() == currentTeacherName.toLowerCase()).toList()
            : rows;

    final absent = shown.where((r) => r['status'] == 'غایب').length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('حضور و غیاب')),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              onPressed: _addAttendance,
              backgroundColor: AppColors.purple,
              foregroundColor: AppColors.bg,
              icon: const Icon(Icons.add_task_rounded),
              label: const Text('ثبت حضور و غیاب'),
            )
          : null,
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.fact_check_rounded,
                        color: AppColors.blue,
                        size: 26,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'دفتر مستقل حضور و غیاب بر اساس دانش‌آموز، کلاس، معلم و تاریخ',
                          style: AppTextStyles.bodyMuted,
                        ),
                      ),
                      if (!isStudent)
                        Text(
                          'غایب: $absent',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.warning,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (shown.isEmpty)
                  GlassCard(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'هنوز رکوردی ثبت نشده است.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMuted,
                    ),
                  ),
                ...shown.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: GlassCard(
                    padding: const EdgeInsets.all(13),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          r['status'] == 'حاضر'
                              ? Icons.check_circle_rounded
                              : r['status'] == 'غایب'
                                  ? Icons.cancel_rounded
                                  : Icons.info_rounded,
                          color: r['status'] == 'حاضر'
                              ? AppColors.success
                              : AppColors.warning,
                          size: 24,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r['student'].toString(),
                                style: AppTextStyles.body.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${r['class']} • ${r['subject']} • ${r['teacherName']}',
                                style: AppTextStyles.caption,
                              ),
                              Text(
                                '${_dateLabel((r['date'] ?? '').toString())}${(r['session'] ?? '').toString().isEmpty ? '' : ' • ${r['session']}'}',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          r['status'].toString(),
                          style: AppTextStyles.body.copyWith(
                            color: r['status'] == 'حاضر'
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                        ),
                        if (canEdit)
                          PopupMenuButton<String>(
                            onSelected: (v) async {
                              final previous = List<Map<String, dynamic>>.from(
                                rows.map((row) => Map<String, dynamic>.from(row)),
                              );
                              if (v == 'delete') {
                                rows.removeWhere((row) =>
                                    row['id'].toString() == r['id'].toString());
                              } else {
                                r['status'] = v;
                              }
                              if (!await _save()) {
                                rows = previous;
                                if (mounted) setState(() {});
                              } else {
                                await _auditLog.record(
                                  action: v == 'delete' ? 'delete' : 'update',
                                  entity: 'attendance',
                                  recordId: (r['id'] ?? '').toString(),
                                  actorRole: role,
                                  actorName: ref.read(displayNameProvider),
                                );
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'حاضر',
                                child: Text('تغییر به حاضر'),
                              ),
                              PopupMenuItem(
                                value: 'غایب',
                                child: Text('تغییر به غایب'),
                              ),
                              PopupMenuItem(
                                value: 'با تأخیر',
                                child: Text('تغییر به با تأخیر'),
                              ),
                              PopupMenuItem(
                                value: 'موجه',
                                child: Text('تغییر به غیبت موجه'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('حذف رکورد'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                )),
              ],
            ),
    );
  }
}

Widget _editField(TextEditingController controller, String label) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: TextField(
        controller: controller,
        textDirection: TextDirection.rtl,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: AppColors.bg.withOpacity(.55),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
