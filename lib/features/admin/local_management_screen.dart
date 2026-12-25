// Version 5 local management workspace. Keeps the existing glass UI language.
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/dana_guide.dart';

class LocalManagementScreen extends ConsumerStatefulWidget {
  const LocalManagementScreen({super.key, required this.module});
  final String module;
  @override
  ConsumerState<LocalManagementScreen> createState() => _LocalManagementScreenState();
}

class _LocalManagementScreenState extends ConsumerState<LocalManagementScreen> {
  List<Map<String, dynamic>> records = [];
  List<Map<String, dynamic>> _studentProfiles = [];
  List<Map<String, dynamic>> _schoolClasses = [];
  String _directoryQuery = '';
  String _schoolScope = '';
  bool loading = true;
  String studentClass = '';
  String studentGrade = '';
  String studentMajor = '';
  String studentFullName = '';
  String parentChildName = '';
  String parentChildClass = '';
  String parentChildGrade = '';
  String parentChildMajor = '';
  String get currentRole => ref.read(roleProvider) ?? 'student';
  bool get admin => currentRole == 'school_manager' || currentRole == 'organization_manager' || currentRole == 'admin';
  bool get canManage {
    if (admin) return true;
    if (currentRole == 'teacher') {
      final teacherId = ref.read(currentTeacherIdProvider);
      final matches = ref.read(teachersProvider).where((t) => t.id == teacherId);
      return matches.isNotEmpty &&
          matches.first.isActive &&
          matches.first.permissions.contains(widget.module);
    }
    return currentRole != 'parent' &&
        (ref.read(rolePermissionsProvider)[currentRole]?.contains(widget.module) ?? false);
  }
  bool get isDirectoryModule => const ['users', 'students', 'teachers', 'classes'].contains(widget.module);
  String get keyName => 'v5_${widget.module}${_schoolScope.isEmpty ? '' : '_$_schoolScope'}';
  String get title => _titles[widget.module] ?? 'مدیریت';

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      _schoolScope = p.getString('daneshyar_vip12_active_school_id') ?? '';
      studentClass = p.getString(_schoolScope.isEmpty ? 'v5_student_class' : 'v5_student_class_$_schoolScope') ?? '';
      parentChildName = p.getString('v8_parent_child_name') ?? '';
      parentChildClass = p.getString('v8_parent_child_class') ?? '';

      final profiles = await ref.read(storageProvider).getStudentProfiles();
      _studentProfiles = profiles;
      final classesRaw = p.getString(_schoolScope.isEmpty ? 'daneshyar_v12_classes' : 'daneshyar_v12_classes_$_schoolScope');
      if (classesRaw != null && classesRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(classesRaw) as List;
          _schoolClasses = decoded.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        } catch (_) {
          await p.setString('daneshyar_corrupt_daneshyar_v12_classes${_schoolScope.isEmpty ? '' : '_$_schoolScope'}', classesRaw);
        }
      }
      final activeId = ref.read(activeStudentIdProvider) ?? p.getString('active_student_id');
      Map<String, dynamic>? scopedProfile;
      if (currentRole == 'student' && activeId != null) {
        for (final profile in profiles) {
          if (profile['id'] == activeId) { scopedProfile = profile; break; }
        }
      } else if (currentRole == 'parent' && parentChildName.isNotEmpty) {
        for (final profile in profiles) {
          final fullName = '${profile['firstName'] ?? ''} ${profile['lastName'] ?? ''}'.trim();
          if (fullName == parentChildName) { scopedProfile = profile; break; }
        }
      }
      if (scopedProfile != null) {
        studentClass = (scopedProfile['classroom'] ?? studentClass).toString();
        studentGrade = _gradeLabel((scopedProfile['grade'] ?? '').toString());
        studentMajor = _trackLabel((scopedProfile['track'] ?? '').toString());
        studentFullName = '${scopedProfile['firstName'] ?? ''} ${scopedProfile['lastName'] ?? ''}'.trim();
        if (currentRole == 'parent') {
          parentChildClass = studentClass;
          parentChildGrade = studentGrade;
          parentChildMajor = studentMajor;
        }
      }
      final raw = p.getString(keyName);
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            records = decoded.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          } else {
            await p.setString('daneshyar_corrupt_$keyName', raw);
          }
        } catch (_) {
          await p.setString('daneshyar_corrupt_$keyName', raw);
          records = [];
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('بارگذاری اطلاعات ناموفق بود: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<bool> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      final saved = await p.setString(keyName, jsonEncode(records));
      if (!saved) throw StateError('ذخیره اطلاعات انجام نشد.');
      if (mounted) setState(() {});
      return true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ذخیره اطلاعات ناموفق بود: $error')),
        );
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(rolePermissionsProvider);
    if (widget.module == 'students' || widget.module == 'classes') {
      ref.watch(teachersProvider);
    }
    if (widget.module == 'students' || widget.module == 'classes') {
      return loading
          ? const Scaffold(
              backgroundColor: Colors.transparent,
              body: Center(child: CircularProgressIndicator()),
            )
          : _buildAcademicDirectory();
    }
    final isStudentView = currentRole == 'student' || currentRole == 'parent';
    final studentName = ref.watch(displayNameProvider);
    final isParent = currentRole == 'parent';
    final linkedName = isParent ? parentChildName : (studentFullName.isNotEmpty ? studentFullName : studentName);
    final linkedClass = isParent ? parentChildClass : studentClass;
    final linkedGrade = isParent ? parentChildGrade : studentGrade;
    final linkedMajor = isParent ? parentChildMajor : studentMajor;
    final teacherId = ref.watch(currentTeacherIdProvider);
    final teacherMatches = ref.watch(teachersProvider).where((t) => t.id == teacherId);
    final activeTeacher = teacherMatches.isEmpty ? null : teacherMatches.first;
    final visible = isStudentView ? records.where((r) {
      final target = (r['student'] ?? '').toString().trim();
      final cls = (r['class'] ?? '').toString().trim();
      final rowGrade = (r['grade'] ?? '').toString().trim();
      final rowMajor = (r['major'] ?? '').toString().trim();
      if (linkedName.isEmpty) return false;
      final targetMatches = target.isEmpty || target == linkedName;
      final classMatches = cls.isEmpty || (linkedClass.isNotEmpty && cls == linkedClass);
      final gradeMatches = rowGrade.isEmpty ||
          (linkedGrade.isNotEmpty && _gradeCode(rowGrade) == _gradeCode(linkedGrade));
      final trackMatches = rowMajor.isEmpty ||
          (linkedMajor.isNotEmpty && _trackCode(rowMajor) == _trackCode(linkedMajor));
      return targetMatches && classMatches && gradeMatches && trackMatches;
    }).toList()
    : currentRole == 'teacher' && (widget.module == 'tasks' || widget.module == 'timetable')
        ? records.where((r) {
            final cls = (r['class'] ?? '').toString().trim();
            final grade = (r['grade'] ?? '').toString().trim();
            final major = (r['major'] ?? '').toString().trim();
            if (activeTeacher == null || !activeTeacher.classes.contains(cls)) return false;
            final gradeAllowed = activeTeacher.grades.any(
                (value) => _gradeCode(value) == _gradeCode(grade));
            final trackAllowed = activeTeacher.tracks.any(
                (value) => _trackCode(value) == _trackCode(major));
            return gradeAllowed && trackAllowed;
          }).toList()
        : records;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(title), actions: [
        if (widget.module == 'about') IconButton(onPressed: () => context.push('/about'), icon: const Icon(Icons.info_outline_rounded)),
      ]),
      body: loading ? const Center(child: CircularProgressIndicator()) : ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          _intro(isStudentView),
          DanaGuide(role: currentRole, message: widget.module == 'tasks' ? (canManage ? 'برای ساخت تکلیف، دکمه افزودن را بزن و پایه، کلاس و مهلت را مشخص کن.' : 'تکلیف‌های مربوط به کلاس خودت اینجا نمایش داده می‌شود.') : widget.module == 'attendance' ? 'وضعیت حضور را از فهرست انتخاب کن؛ گزارش‌های نیازمند تأیید را معاون بررسی می‌کند.' : 'از گزینه‌های این صفحه برای مشاهده و مدیریت اطلاعات همین بخش استفاده کن.'),
          if (isDirectoryModule && canManage) ...[
            const SizedBox(height: 12), _classSummary(),
          ],
          const SizedBox(height: 14),
          if (visible.isEmpty) GlassCard(padding: const EdgeInsets.all(20), child: Column(children: [
            const Icon(Icons.inbox_rounded, color: AppColors.textMuted, size: 34), const SizedBox(height: 8),
            Text(isStudentView ? 'موردی برای نمایش نیست' : 'هنوز موردی ثبت نشده', style: AppTextStyles.h2),
            const SizedBox(height: 4), Text(isStudentView ? 'اطلاعاتی که مدیر برای کلاس شما ثبت کند اینجا دیده می‌شود.' : 'از دکمه افزودن برای ثبت اطلاعات استفاده کن.', style: AppTextStyles.caption, textAlign: TextAlign.center),
          ])),
          ...visible.map((r) => _recordTile(r, isStudentView)),
          if (widget.module == 'chat' && isStudentView) ...[
            const SizedBox(height: 10), Text('پیام‌های ثبت‌شده در این دستگاه نمایش داده می‌شوند.', style: AppTextStyles.caption, textAlign: TextAlign.center),
          ],
          if (widget.module == 'server') _serverInfo(),
        ],
      ),
      floatingActionButton: canManage || (currentRole == 'parent' && widget.module == 'chat')
          ? FloatingActionButton.extended(onPressed: () => _edit(), backgroundColor: AppColors.purple, foregroundColor: AppColors.bg, icon: const Icon(Icons.add_rounded), label: Text(canManage ? 'افزودن' : 'پیام به مدیر'))
          : null,
    );
  }

  Future<void> _saveAcademicClasses() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_schoolScope.isEmpty ? 'daneshyar_v12_classes' : 'daneshyar_v12_classes_$_schoolScope', jsonEncode(_schoolClasses));
  }

  Future<void> _createAcademicClass() async {
    final name = TextEditingController();
    var grade = 10;
    var track = 'experimental';
    String? teacherId;
    final teachers = ref.read(teachersProvider).where((t) => t.isActive).toList();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
        backgroundColor: AppColors.panel,
        title: const Text('ساخت کلاس جدید'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'نام کلاس *')),
          DropdownButtonFormField<int>(
            value: grade,
            decoration: const InputDecoration(labelText: 'پایه'),
            items: const [10, 11, 12].map((v) => DropdownMenuItem(value: v, child: Text('پایه $v'))).toList(),
            onChanged: (v) => setDialog(() => grade = v ?? grade),
          ),
          DropdownButtonFormField<String>(
            value: track,
            decoration: const InputDecoration(labelText: 'رشته'),
            items: const [
              DropdownMenuItem(value: 'experimental', child: Text('علوم تجربی')),
              DropdownMenuItem(value: 'math', child: Text('ریاضی و فیزیک')),
              DropdownMenuItem(value: 'humanities', child: Text('علوم انسانی')),
            ],
            onChanged: (v) => setDialog(() => track = v ?? track),
          ),
          DropdownButtonFormField<String?>(
            value: teacherId,
            decoration: const InputDecoration(labelText: 'معلم مسئول (اختیاری)'),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('بعداً تعیین می‌کنم')),
              for (final t in teachers) DropdownMenuItem<String?>(value: t.id, child: Text('${t.fullName} • کد ${t.personnelCode ?? '—'}')),
            ],
            onChanged: (v) => setDialog(() => teacherId = v),
          ),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ساخت کلاس')),
        ],
      )),
    );
    if (result == true && name.text.trim().isNotEmpty) {
      final id = 'class_${DateTime.now().microsecondsSinceEpoch}';
      final teacherMatches = teachers.where((t) => t.id == teacherId).toList();
      final teacher = teacherMatches.isEmpty ? null : teacherMatches.first;
      final row = <String, dynamic>{
        'id': id, 'name': name.text.trim(), 'grade': grade,
        'track': track, 'teacherId': teacherId,
        'teacherName': teacher?.fullName ?? '', 'studentIds': <String>[],
        'createdAt': DateTime.now().toIso8601String(),
      };
      setState(() => _schoolClasses = [..._schoolClasses, row]);
      await _saveAcademicClasses();
      if (teacher != null) {
        await ref.read(teachersProvider.notifier).update(teacher.copyWith(
          classes: [...teacher.classes.where((v) => v != id), id],
          grades: [...teacher.grades.where((v) => v != '$grade'), '$grade'],
          tracks: [...teacher.tracks.where((v) => v != track), track],
        ));
      }
    }
    name.dispose();
  }

  Future<void> _assignStudentToClass(Map<String, dynamic> classroom) async {
    final query = TextEditingController();
    Map<String, dynamic>? selected;
    final candidates = _studentProfiles.where((p) =>
      int.tryParse(p['grade']?.toString() ?? '') == int.tryParse(classroom['grade']?.toString() ?? '') &&
      p['track']?.toString() == classroom['track']?.toString()).toList();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) {
        final q = query.text.trim().toLowerCase();
        final matches = candidates.where((p) {
          final id = (p['id'] ?? '').toString().toLowerCase();
          final username = (p['username'] ?? '').toString().toLowerCase();
          final full = '${p['firstName'] ?? ''} ${p['lastName'] ?? ''}'.toLowerCase();
          return q.isEmpty || id.contains(q) || username.contains(q) || full.contains(q);
        }).toList();
        return AlertDialog(
          backgroundColor: AppColors.panel,
          title: Text('افزودن دانش‌آموز به ${classroom['name']}'),
          content: SizedBox(width: 440, child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: query, decoration: const InputDecoration(
              labelText: 'جست‌وجو با شناسه، نام یا نام کاربری',
              prefixIcon: Icon(Icons.search_rounded),
            ), onChanged: (_) => setDialog(() => selected = null)),
            const SizedBox(height: 8),
            Flexible(child: ListView.builder(
              shrinkWrap: true,
              itemCount: matches.length,
              itemBuilder: (_, i) {
                final p = matches[i];
                final id = p['id'].toString();
                final chosen = selected?['id'] == id;
                return ListTile(
                  selected: chosen,
                  leading: CircleAvatar(child: Text((p['firstName'] ?? '؟').toString().isEmpty ? '؟' : (p['firstName'] ?? '؟').toString().characters.first)),
                  title: Text('${p['firstName'] ?? ''} ${p['lastName'] ?? ''}'),
                  subtitle: Text('شناسه: $id • @${p['username'] ?? ''}'),
                  trailing: chosen ? const Icon(Icons.check_circle, color: AppColors.success) : null,
                  onTap: () => setDialog(() => selected = p),
                );
              },
            )),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(onPressed: selected == null ? null : () => Navigator.pop(ctx, true), child: const Text('افزودن به کلاس')),
          ],
        );
      }),
    );
    if (result == true && selected != null) {
      final studentId = selected!['id'].toString();
      final classId = classroom['id'].toString();
      await ref.read(storageProvider).updateStudentProfile(studentId, {
        'classroom': classId,
        'enrollmentStatus': 'فعال',
      });
      final updated = _schoolClasses.map((row) {
        final ids = List<String>.from(row['studentIds'] as List? ?? const [])
          ..removeWhere((id) => id == studentId);
        if (row['id'] == classId && !ids.contains(studentId)) ids.add(studentId);
        return {...row, 'studentIds': ids};
      }).toList();
      setState(() {
        _schoolClasses = updated;
        _studentProfiles = _studentProfiles.map((p) =>
          p['id'] == studentId ? {...p, 'classroom': classId, 'enrollmentStatus': 'فعال'} : p
        ).toList();
      });
      await _saveAcademicClasses();
    }
    query.dispose();
  }

  Future<void> _assignTeacher(Map<String, dynamic> classroom) async {
    final teachers = ref.read(teachersProvider).where((t) => t.isActive).toList();
    if (teachers.isEmpty) return;
    String? selectedId = classroom['teacherId']?.toString();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
        backgroundColor: AppColors.panel,
        title: const Text('تخصیص معلم به کلاس'),
        content: DropdownButtonFormField<String>(
          value: teachers.any((t) => t.id == selectedId) ? selectedId : null,
          decoration: const InputDecoration(labelText: 'معلم'),
          items: [for (final t in teachers) DropdownMenuItem(value: t.id, child: Text('${t.fullName} • کد ${t.personnelCode ?? '—'}'))],
          onChanged: (v) => setDialog(() => selectedId = v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: selectedId == null ? null : () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
        ],
      )),
    );
    if (result == true && selectedId != null) {
      final oldId = classroom['teacherId']?.toString();
      final newTeacher = teachers.firstWhere((t) => t.id == selectedId);
      final updated = _schoolClasses.map((row) => row['id'] == classroom['id']
        ? {...row, 'teacherId': newTeacher.id, 'teacherName': newTeacher.fullName} : row).toList();
      setState(() => _schoolClasses = updated);
      await _saveAcademicClasses();
      if (oldId != null && oldId != newTeacher.id) {
        final old = ref.read(teachersProvider).where((t) => t.id == oldId);
        if (old.isNotEmpty) {
          await ref.read(teachersProvider.notifier).update(old.first.copyWith(
            classes: old.first.classes.where((id) => id != classroom['id']).toList(),
          ));
        }
      }
      if (!newTeacher.classes.contains(classroom['id'])) {
        await ref.read(teachersProvider.notifier).update(newTeacher.copyWith(
          classes: [...newTeacher.classes, classroom['id'].toString()],
          grades: [...newTeacher.grades.where((v) => v != classroom['grade'].toString()), classroom['grade'].toString()],
          tracks: [...newTeacher.tracks.where((v) => v != classroom['track'].toString()), classroom['track'].toString()],
        ));
      }
    }
  }

  Widget _buildAcademicDirectory() {
    final allTeachers = ref.watch(teachersProvider);
    final isClasses = widget.module == 'classes';
    final query = _directoryQuery.trim().toLowerCase();
    final students = _studentProfiles.where((p) {
      final text = '${p['firstName'] ?? ''} ${p['lastName'] ?? ''} ${p['id'] ?? ''} ${p['username'] ?? ''}'.toLowerCase();
      return query.isEmpty || text.contains(query);
    }).toList();
    final shownClasses = _schoolClasses.where((c) {
      final text = '${c['name'] ?? ''} ${c['id'] ?? ''}'.toLowerCase();
      return query.isEmpty || text.contains(query);
    }).toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(isClasses ? 'مدیریت کلاس‌ها' : 'پرونده دانش‌آموزان')),
      floatingActionButton: isClasses ? FloatingActionButton.extended(
        onPressed: _createAcademicClass,
        icon: const Icon(Icons.add_rounded),
        label: const Text('ساخت کلاس'),
      ) : null,
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 90), children: [
        DanaGuide(role: currentRole, message: isClasses
          ? 'کلاس بساز، پایه و رشته را مشخص کن، معلم مسئول را تعیین کن و با شناسه دانش‌آموز او را به کلاس اضافه کن.'
          : 'ثبت‌نام‌ها را جست‌وجو کن و هر دانش‌آموز را در کلاس درست قرار بده.'),
        TextField(
          onChanged: (v) => setState(() => _directoryQuery = v),
          decoration: const InputDecoration(
            hintText: 'جست‌وجو با نام، شناسه یا نام کاربری',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 12),
        if (isClasses) ...[
          if (shownClasses.isEmpty) const GlassCard(padding: EdgeInsets.all(18), child: Text('هنوز کلاسی ساخته نشده است.')),
          ...shownClasses.map((row) {
            final count = (row['studentIds'] as List? ?? const []).length;
            final assigned = allTeachers.where((teacher) => teacher.id == row['teacherId']?.toString());
            final personnelCode = assigned.isEmpty ? '—' : (assigned.first.personnelCode ?? 'ثبت نشده');
            return Padding(padding: const EdgeInsets.only(bottom: 10), child: GlassCard(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(row['name']?.toString() ?? 'کلاس', style: AppTextStyles.h2),
                Text('پایه ${row['grade']} • ${_trackLabel(row['track'].toString())}', style: AppTextStyles.caption),
                Text('معلم: ${row['teacherName']?.toString().isNotEmpty == true ? row['teacherName'] : 'تعیین نشده'} • کد پرسنلی: $personnelCode • $count دانش‌آموز', style: AppTextStyles.caption),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  OutlinedButton.icon(onPressed: () => _assignStudentToClass(row), icon: const Icon(Icons.person_add_alt_1), label: const Text('افزودن دانش‌آموز')),
                  OutlinedButton.icon(onPressed: () => _assignTeacher(row), icon: const Icon(Icons.cast_for_education), label: const Text('تخصیص معلم')),
                ]),
              ]),
            ));
          }),
        ] else ...[
          if (students.isEmpty) const GlassCard(padding: EdgeInsets.all(18), child: Text('هنوز دانش‌آموزی ثبت‌نام نکرده است.')),
          ...students.map((p) {
            final classId = (p['classroom'] ?? '').toString();
            final classroom = _schoolClasses.where((c) => c['id'] == classId);
            final className = classroom.isEmpty ? 'تعیین نشده' : classroom.first['name'].toString();
            final photoPath = (p['photoPath'] ?? '').toString();
            final hasPhoto = photoPath.isNotEmpty && File(photoPath).existsSync();
            return Padding(padding: const EdgeInsets.only(bottom: 8), child: GlassCard(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                CircleAvatar(
                  backgroundImage: hasPhoto ? FileImage(File(photoPath)) : null,
                  child: hasPhoto ? null : const Icon(Icons.person_outline_rounded),
                ),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${p['firstName'] ?? ''} ${p['lastName'] ?? ''}', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                  Text('شناسه: ${p['id']} • پایه ${p['grade'] ?? '—'} • $className', style: AppTextStyles.caption),
                  Text('وضعیت: ${p['enrollmentStatus'] ?? 'در انتظار تعیین کلاس'}', style: AppTextStyles.caption),
                ])),
                IconButton(tooltip: 'تخصیص کلاس', onPressed: () async {
                  final matching = _schoolClasses.where((c) =>
                    c['grade'] == p['grade'] && c['track'] == p['track']).toList();
                  if (matching.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ابتدا برای پایه و رشته این دانش‌آموز کلاس بساز.')));
                    return;
                  }
                  Map<String, dynamic>? selected = matching.first;
                  final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
                    title: const Text('تخصیص کلاس'),
                    content: DropdownButtonFormField<String>(
                      value: selected!['id'].toString(),
                      items: [for (final cl in matching) DropdownMenuItem(value: cl['id'].toString(), child: Text(cl['name'].toString()))],
                      onChanged: (v) => selected = matching.firstWhere((cl) => cl['id'].toString() == v),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
                      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
                    ],
                  ));
                  if (ok == true && selected != null) {
                    await ref.read(storageProvider).updateStudentProfile(p['id'].toString(), {
                      'classroom': selected!['id'].toString(), 'enrollmentStatus': 'فعال',
                    });
                    setState(() => _studentProfiles = _studentProfiles.map((v) =>
                      v['id'] == p['id'] ? {...v, 'classroom': selected!['id'], 'enrollmentStatus': 'فعال'} : v
                    ).toList());
                    final studentId = p['id'].toString();
                    final targetClassId = selected!['id'].toString();
                    setState(() => _schoolClasses = _schoolClasses.map((cl) {
                      final ids = List<String>.from(cl['studentIds'] as List? ?? const [])
                        ..removeWhere((id) => id == studentId);
                      if (cl['id'] == targetClassId) ids.add(studentId);
                      return {...cl, 'studentIds': ids};
                    }).toList());
                    await _saveAcademicClasses();
                  }
                }, icon: const Icon(Icons.meeting_room_outlined, color: AppColors.blue)),
              ]),
            ));
          }),
        ],
      ]),
    );
  }

  String _gradeLabel(String value) {
    switch (value) {
      case '10': case 'grade_10': return 'دهم';
      case '11': case 'grade_11': return 'یازدهم';
      case '12': case 'grade_12': return 'دوازدهم';
      default: return value;
    }
  }

  String _gradeCode(String value) {
    final v = value.trim().toLowerCase().replaceAll('پایه ', '');
    switch (v) {
      case '10': case 'grade_10': case 'دهم': return '10';
      case '11': case 'grade_11': case 'یازدهم': return '11';
      case '12': case 'grade_12': case 'دوازدهم': return '12';
      default: return v;
    }
  }

  String _trackLabel(String value) {
    switch (value) {
      case 'experimental': return 'تجربی';
      case 'math': return 'ریاضی';
      case 'humanities': return 'انسانی';
      default: return value;
    }
  }

  String _trackCode(String value) {
    final v = value.trim().toLowerCase();
    switch (v) {
      case 'experimental': case 'تجربی': case 'علوم تجربی': return 'experimental';
      case 'math': case 'ریاضی': case 'ریاضی و فیزیک': return 'math';
      case 'humanities': case 'انسانی': case 'علوم انسانی': return 'humanities';
      default: return v;
    }
  }

  Widget _intro(bool student) => GlassCard(
    padding: const EdgeInsets.all(15),
    gradient: LinearGradient(colors: [AppColors.purpleDark.withOpacity(.34), AppColors.panel]),
    child: Row(children: [
      const Icon(Icons.auto_awesome_rounded, color: AppColors.blue, size: 27), const SizedBox(width: 11),
      Expanded(child: Text(student ? 'اطلاعات ثبت‌شده برای کلاس شما' : 'مدیریت محلی • تغییرات روی همین دستگاه ذخیره می‌شوند', style: AppTextStyles.bodyMuted)),
      if (!student) const Icon(Icons.cloud_off_rounded, color: AppColors.success),
    ]),
  );

  Widget _classSummary() {
    final counts = <String, int>{};
    for (final r in records) { final c = (r['class'] ?? 'بدون کلاس').toString(); counts[c] = (counts[c] ?? 0) + 1; }
    return GlassCard(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('آمار کلاس‌ها', style: AppTextStyles.h2), const SizedBox(height: 8), Text(counts.isEmpty ? 'هنوز دانش‌آموزی ثبت نشده است.' : counts.entries.map((e) => '${e.key}: ${e.value} نفر').join('  •  '), style: AppTextStyles.caption)]));
  }

  Widget _recordTile(Map<String, dynamic> r, bool student) {
    final done = r['done'] == true;
    final status = (r['status'] ?? '').toString();
    final teacherOwnsRecord = currentRole != 'teacher' ||
        r['teacherId'] == ref.read(currentTeacherIdProvider);
    final canEditRecord = canManage && teacherOwnsRecord;
    return TweenAnimationBuilder<double>(tween: Tween(begin: 0.96, end: 1), duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic, builder: (context, value, child) => Transform.scale(scale: value, child: child), child: Padding(padding: const EdgeInsets.only(bottom: 10), child: GlassCard(
      padding: const EdgeInsets.all(14), borderColor: done ? AppColors.success.withOpacity(.3) : AppColors.stroke,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 38, height: 38, decoration: BoxDecoration(color: AppColors.purple.withOpacity(.14), borderRadius: BorderRadius.circular(12)), child: Icon(_icon, color: AppColors.purple)),
        const SizedBox(width: 11), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text((r['title'] ?? r['name'] ?? 'بدون عنوان').toString(), style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
          if ((r['body'] ?? '').toString().isNotEmpty) ...[const SizedBox(height: 4), Text(r['body'].toString(), style: AppTextStyles.bodyMuted)],
          if ((r['attachmentName'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.attach_file_rounded, size: 15, color: AppColors.blue),
              const SizedBox(width: 4),
              Expanded(child: Text(r['attachmentName'].toString(), style: AppTextStyles.caption)),
              IconButton(
                tooltip: 'باز کردن پیوست',
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                onPressed: () async {
                  final path = r['attachmentPath']?.toString() ?? '';
                  if (path.isNotEmpty) {
                    final opened = await launchUrl(Uri.file(path), mode: LaunchMode.externalApplication);
                    if (!opened && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('برنامه‌ای برای بازکردن این فایل پیدا نشد.')));
                    }
                  }
                },
              ),
            ]),
          ],
          const SizedBox(height: 5), Text([r['grade'], r['major'], r['class'], r['student'], r['extra'], status].where((e) => e != null && e.toString().isNotEmpty).join(' • '), style: AppTextStyles.caption),
          if (widget.module == 'tasks' && !student) Text(done ? 'وضعیت: انجام‌شده' : 'وضعیت: انجام‌نشده', style: AppTextStyles.caption.copyWith(color: done ? AppColors.success : AppColors.warning)),
        ])),
        if (canEditRecord && widget.module == 'tasks') IconButton(onPressed: () async {
          final previous = r['done'] == true;
          r['done'] = !previous;
          if (!await _save()) { r['done'] = previous; if (mounted) setState(() {}); }
        }, icon: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, color: done ? AppColors.success : AppColors.warning)),
        if (canEditRecord) PopupMenuButton<String>(onSelected: (v) async {
          if (v == 'edit') {
            await _edit(existing: r);
          } else {
            final index = records.indexOf(r);
            if (index < 0) return;
            records.removeAt(index);
            if (!await _save()) { records.insert(index, r); if (mounted) setState(() {}); }
          }
        }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('ویرایش')), PopupMenuItem(value: 'delete', child: Text('حذف'))]),
        if (!canManage && widget.module == 'chat') IconButton(onPressed: () => _edit(replyTo: r), icon: const Icon(Icons.reply_rounded, color: AppColors.blue)),
      ]),
    )));
  }

  IconData get _icon => switch (widget.module) {
    'tasks' => Icons.task_alt_rounded, 'announcements' => Icons.notifications_active_rounded,
    'timetable' => Icons.calendar_month_rounded, 'attendance' => Icons.fact_check_rounded,
    'tomorrow' => Icons.event_note_rounded, 'chat' => Icons.chat_bubble_outline_rounded,
    'users' || 'students' => Icons.people_alt_rounded, 'teachers' => Icons.cast_for_education_rounded, 'classes' => Icons.meeting_room_rounded, 'server' => Icons.dns_rounded, 'music' => Icons.music_note_rounded,
    _ => Icons.tune_rounded,
  };

  Future<void> _edit({Map<String, dynamic>? existing, Map<String, dynamic>? replyTo}) async {
    final titleC = TextEditingController(text: existing?['title']?.toString() ?? (replyTo == null ? '' : 'پاسخ به: ${replyTo['title']}'));
    final bodyC = TextEditingController(text: existing?['body']?.toString() ?? '');
    final nameC = TextEditingController(text: existing?['name']?.toString() ?? '');
    final studentC = TextEditingController(text: existing?['student']?.toString() ?? '');
    final teacherId = ref.read(currentTeacherIdProvider);
    final teacherMatches = ref.read(teachersProvider).where((t) => t.id == teacherId);
    final assignedTeacher = teacherMatches.isEmpty ? null : teacherMatches.first;
    final defaultClass = assignedTeacher?.classes.isNotEmpty == true
        ? assignedTeacher!.classes.first : studentClass;
    final defaultGrade = assignedTeacher?.grades.isNotEmpty == true
        ? _gradeLabel(assignedTeacher!.grades.first) : 'دهم';
    final defaultMajor = assignedTeacher?.tracks.isNotEmpty == true
        ? _trackLabel(assignedTeacher!.tracks.first) : 'تجربی';
    final classC = TextEditingController(text: existing?['class']?.toString() ?? defaultClass);
    final gradeC = TextEditingController(text: existing?['grade']?.toString() ?? defaultGrade);
    final majorC = TextEditingController(text: existing?['major']?.toString() ?? defaultMajor);
    final extraC = TextEditingController(text: existing?['extra']?.toString() ?? '');
    bool done = existing?['done'] == true;
    String attendanceStatus = existing?['status']?.toString() ?? 'حاضر';
    String? attachmentPath = existing?['attachmentPath']?.toString();
    String? attachmentName = existing?['attachmentName']?.toString();
    final result = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, backgroundColor: AppColors.panel, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))), builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) => Padding(
      padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(ctx).viewInsets.bottom + 22),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(existing == null ? (widget.module == 'chat' ? 'ارسال پیام' : 'ثبت مورد جدید') : 'ویرایش اطلاعات', style: AppTextStyles.h2), const SizedBox(height: 14),
        if (isDirectoryModule) ...[
          _field(nameC, widget.module == 'classes' ? 'نام کلاس *' : 'نام و نام خانوادگی *'),
          if (widget.module != 'teachers') _field(gradeC, 'پایه تحصیلی'),
          if (widget.module != 'teachers') _field(majorC, 'رشته تحصیلی'),
          if (widget.module != 'classes') _field(classC, 'کلاس / کلاس‌های مرتبط'),
          if (widget.module != 'students') _field(extraC, widget.module == 'teachers' ? 'درس یا حوزه تدریس' : 'نام معلم مسئول کلاس'),
        ] else ...[
          _field(titleC, widget.module == 'chat' ? 'موضوع پیام' : 'عنوان *'),
          _field(bodyC, 'توضیحات / متن', maxLines: 3),
          if (widget.module != 'chat') ...[
            _field(gradeC, 'پایه (خالی = همه پایه‌ها)'), _field(majorC, 'رشته (خالی = همه رشته‌ها)'), _field(classC, 'کلاس (خالی = همه کلاس‌ها)'),
            if (widget.module == 'tasks' || widget.module == 'tomorrow' || widget.module == 'attendance') _field(studentC, 'نام دانش‌آموز (اختیاری)'),
            if (widget.module == 'server') _field(extraC, 'آدرس سرور / پورت / توضیحات اتصال'),
            if (widget.module == 'music') _field(extraC, 'نام یا مسیر فایل موسیقی'),
          ],
        ],
        if (widget.module == 'attendance' && canManage) DropdownButtonFormField<String>(
          value: attendanceStatus,
          decoration: const InputDecoration(labelText: 'وضعیت حضور'),
          items: const [
            DropdownMenuItem(value: 'حاضر', child: Text('حاضر')),
            DropdownMenuItem(value: 'غایب', child: Text('غایب')),
            DropdownMenuItem(value: 'با تأخیر', child: Text('با تأخیر')),
            DropdownMenuItem(value: 'موجه', child: Text('غیبت موجه')),
          ],
          onChanged: (value) => setSheet(() => attendanceStatus = value ?? 'حاضر'),
        ),
        if (widget.module == 'tasks' && canManage) CheckboxListTile(value: done, onChanged: (v) => setSheet(() => done = v ?? false), title: const Text('انجام‌شده توسط دانش‌آموز'), contentPadding: EdgeInsets.zero),
        if (widget.module == 'tasks' && canManage) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              final picked = await FilePicker.platform.pickFiles(
                type: FileType.custom,
                allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
                withData: false,
              );
              if (picked == null || picked.files.single.path == null) return;
              final source = File(picked.files.single.path!);
              final directory = await getApplicationDocumentsDirectory();
              final folder = Directory('\${directory.path}/daneshyar_attachments');
              await folder.create(recursive: true);
              final safeName = picked.files.single.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
              final target = File('\${folder.path}/\${DateTime.now().microsecondsSinceEpoch}_$safeName');
              await source.copy(target.path);
              setSheet(() {
                attachmentPath = target.path;
                attachmentName = picked.files.single.name;
              });
            },
            icon: const Icon(Icons.attach_file_rounded),
            label: Text(attachmentName ?? 'پیوست PDF یا تصویر صفحه کتاب'),
          ),
          if (attachmentPath != null)
            Align(alignment: Alignment.centerRight, child: TextButton(
              onPressed: () => setSheet(() { attachmentPath = null; attachmentName = null; }),
              child: const Text('حذف پیوست'),
            )),
        ],
        const SizedBox(height: 12), GlassButton(
          label: existing == null ? 'ذخیره' : 'ثبت تغییرات',
          icon: Icons.check_rounded,
          onPressed: () {
            final valid = isDirectoryModule
                ? nameC.text.trim().isNotEmpty
                : widget.module == 'chat'
                    ? bodyC.text.trim().isNotEmpty
                    : titleC.text.trim().isNotEmpty;
            if (!valid) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('لطفاً فیلدهای ضروری را تکمیل کنید.')),
              );
              return;
            }
            Navigator.pop(ctx, true);
          },
        ),
      ])),
    )));
    if (result == true) {
      if (currentRole == 'teacher' && (widget.module == 'tasks' || widget.module == 'timetable')) {
        final teacherId = ref.read(currentTeacherIdProvider);
        final assigned = ref.read(teachersProvider).where((t) => t.id == teacherId);
        final allowedClasses = assigned.isEmpty ? <String>[] : assigned.first.classes;
        final allowedGrades = assigned.isEmpty ? <String>[] : assigned.first.grades;
        final allowedTracks = assigned.isEmpty ? <String>[] : assigned.first.tracks;
        final gradeAllowed = allowedGrades.any(
            (value) => _gradeCode(value) == _gradeCode(gradeC.text));
        final trackAllowed = allowedTracks.any(
            (value) => _trackCode(value) == _trackCode(majorC.text));
        if (allowedClasses.isEmpty ||
            !allowedClasses.contains(classC.text.trim()) ||
            !gradeAllowed || !trackAllowed) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('این مورد فقط برای پایه، رشته و کلاس اختصاص‌یافته به معلم قابل ثبت است.')),
          );
          titleC.dispose(); bodyC.dispose(); nameC.dispose(); studentC.dispose();
          classC.dispose(); gradeC.dispose(); majorC.dispose(); extraC.dispose();
          return;
        }
      }
      final item = <String, dynamic>{
        'id': existing?['id'] ?? DateTime.now().microsecondsSinceEpoch.toString(),
        'title': isDirectoryModule ? nameC.text.trim() : titleC.text.trim(),
        'name': nameC.text.trim(), 'body': bodyC.text.trim(), 'student': studentC.text.trim(),
        'class': classC.text.trim(), 'grade': gradeC.text.trim(), 'major': majorC.text.trim(),
        'extra': extraC.text.trim(),
        'teacherId': currentRole == 'teacher'
            ? ref.read(currentTeacherIdProvider)
            : existing?['teacherId'],
        'teacherName': currentRole == 'teacher'
            ? assignedTeacher?.fullName
            : existing?['teacherName'],
        'status': widget.module == 'attendance' ? attendanceStatus : (existing?['status'] ?? ''),
        'done': done, 'attachmentPath': attachmentPath, 'attachmentName': attachmentName, 'createdAt': existing?['createdAt'] ?? DateTime.now().toIso8601String(),
      };
      if (widget.module == 'chat' && replyTo != null) item['body'] = 'پاسخ مدیر: ${bodyC.text.trim()}';
      final previous = List<Map<String, dynamic>>.from(records);
      if (existing == null) {
        records.insert(0, item);
      } else {
        final i = records.indexWhere((record) => record['id'].toString() == existing['id'].toString());
        if (i >= 0) records[i] = item;
      }
      if (!await _save()) {
        records = previous;
        if (mounted) setState(() {});
      }
    }
    titleC.dispose(); bodyC.dispose(); nameC.dispose(); studentC.dispose();
    classC.dispose(); gradeC.dispose(); majorC.dispose(); extraC.dispose();
  }

  Widget _field(TextEditingController c, String label, {int maxLines = 1}) => Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: c, maxLines: maxLines, textDirection: TextDirection.rtl, decoration: InputDecoration(labelText: label, filled: true, fillColor: AppColors.bg.withOpacity(.55), border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none))));

  Widget _serverInfo() => GlassCard(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('اتصال آماده توسعه', style: AppTextStyles.h2), const SizedBox(height: 6), Text('این بخش فعلاً تنظیمات نمایشی کلاس، نام سرور، پورت و مسیر اتصال فنوتک را نگه می‌دارد و هیچ ارتباط واقعی برقرار نمی‌کند. برای اتصال واقعی، مستندات API و کلیدهای دسترسی رسمی لازم است.', style: AppTextStyles.caption)]));

}

const Map<String, String> _titles = {
  'users':'مدیریت کاربران','students':'مدیریت دانش‌آموزان','teachers':'مدیریت معلمان','classes':'مدیریت کلاس‌ها','tasks':'مدیریت تکالیف','announcements':'مدیریت اعلان‌ها و اطلاعیه مدارس',
  'timetable':'برنامه کلاسی','attendance':'حضور و غیاب','tomorrow':'تکالیف فردا','chat':'پیام به مدیر',
  'server':'اتصال سرور فنوتک','music':'مدیریت موسیقی','appearance':'ظاهر و رنگ‌بندی','stats':'آمار محلی','general':'تنظیمات عمومی',
};

class StudentToolsScreen extends StatefulWidget {
  const StudentToolsScreen({super.key});
  @override State<StudentToolsScreen> createState() => _StudentToolsScreenState();
}
class _StudentToolsScreenState extends State<StudentToolsScreen> {
  String _schoolScope = '';
  String studentClass = '';
  String parentChildName = '';
  String parentChildClass = '';
  static const items = [
    ('tasks','تکالیف من',Icons.task_alt_rounded),('tomorrow','تکالیف فردا',Icons.event_note_rounded),
    ('announcements','اطلاعیه‌ها و تعطیلی مدارس',Icons.notifications_active_rounded),('timetable','برنامه کلاسی',Icons.calendar_month_rounded),
    ('attendance','وضعیت حضور و غیاب',Icons.fact_check_rounded),('chat','پیام به مدیر',Icons.chat_rounded),
  ];
  @override void initState() { super.initState(); _loadClass(); }
  Future<void> _loadClass() async { final p = await SharedPreferences.getInstance(); _schoolScope = p.getString('daneshyar_vip12_active_school_id') ?? ''; if (mounted) setState(() => studentClass = p.getString(_schoolScope.isEmpty ? 'v5_student_class' : 'v5_student_class_$_schoolScope') ?? ''); }
  Future<void> _chooseClass() async {
    final c = TextEditingController(text: studentClass);
    final value = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(title: const Text('کلاس من'), content: TextField(controller: c, textDirection: TextDirection.rtl, decoration: const InputDecoration(hintText: 'مثلاً ۱۰ تجربی ۱')), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('لغو')), TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('ذخیره'))]));
    if (value != null && value.isNotEmpty) { final p = await SharedPreferences.getInstance(); await p.setString(_schoolScope.isEmpty ? 'v5_student_class' : 'v5_student_class_$_schoolScope', value); if (mounted) setState(() => studentClass = value); }
  }
  @override Widget build(BuildContext context) => Scaffold(backgroundColor: Colors.transparent, appBar: AppBar(title: const Text('امکانات مدرسه')), body: ListView(padding: const EdgeInsets.all(18), children: [
    const DanaGuide(role: 'student', message: 'تکالیف و اطلاعیه‌های مخصوص کلاس خودت را از این بخش دنبال کن.'),
    GlassCard(padding: const EdgeInsets.all(14), onTap: _chooseClass, child: Row(children: [const Icon(Icons.school_rounded, color: AppColors.blue), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('کلاس من', style: AppTextStyles.body), Text(studentClass.isEmpty ? 'برای دیدن اطلاعات کلاس، کلاس خود را ثبت کن' : studentClass, style: AppTextStyles.caption)])), const Icon(Icons.edit_rounded, color: AppColors.textMuted)])),
    const SizedBox(height: 14),
    ...items.map((e) => Padding(padding: const EdgeInsets.only(bottom: 10), child: GlassCard(onTap: () => context.push('/manage/${e.$1}'), padding: const EdgeInsets.all(16), child: Row(children: [Icon(e.$3, color: AppColors.blue), const SizedBox(width: 12), Expanded(child: Text(e.$2, style: AppTextStyles.body)), const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted)])))),
  ]));
}
