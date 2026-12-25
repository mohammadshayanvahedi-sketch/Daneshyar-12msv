// ===== Video management (VIP 12) =====
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../data/models/video_item.dart';
import '../../data/models/curriculum.dart';
import '../teacher/teacher_scope.dart';

class VideoManagementScreen extends ConsumerStatefulWidget {
  const VideoManagementScreen({super.key});
  @override
  ConsumerState<VideoManagementScreen> createState() => _VideoManagementScreenState();
}

class _VideoManagementScreenState extends ConsumerState<VideoManagementScreen> {
  AcademicGrade _grade = AcademicGrade.grade10;
  AcademicTrack _track = AcademicTrack.experimental;

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(roleProvider);
    final teacherId = ref.watch(currentTeacherIdProvider);
    final teacherMatches = ref.watch(teachersProvider).where((t) => t.id == teacherId);
    final teacher = teacherMatches.isEmpty ? null : teacherMatches.first;
    final allowedGrades = role == 'teacher' ? teacherAllowedGrades(teacher) : AcademicGrade.values;
    final allowedTracks = role == 'teacher' ? teacherAllowedTracks(teacher) : AcademicTrack.values;
    if (role == 'teacher' && (allowedGrades.isEmpty || allowedTracks.isEmpty)) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('مدیریت ویدئوها')),
        body: const Center(child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('مدیر هنوز پایه و رشته مجاز را برای حساب شما تعیین نکرده است.'),
        )),
      );
    }
    if (!allowedGrades.contains(_grade) && allowedGrades.isNotEmpty) _grade = allowedGrades.first;
    if (!allowedTracks.contains(_track) && allowedTracks.isNotEmpty) _track = allowedTracks.first;

    final videos = ref.watch(videosProvider).where((video) =>
      video.grade == _grade.number && video.track == _track.id
    ).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('مدیریت ویدئوها')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: AppColors.purple,
        icon: const Icon(Icons.add_rounded),
        label: const Text('ویدئوی جدید'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
        children: [
          GlassCard(padding: const EdgeInsets.all(12), child: Column(children: [
            DropdownButtonFormField<AcademicGrade>(
              value: _grade,
              decoration: const InputDecoration(labelText: 'پایه'),
              items: [for (final g in allowedGrades) DropdownMenuItem(value: g, child: Text(g.title))],
              onChanged: (v) => setState(() => _grade = v ?? _grade),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<AcademicTrack>(
              value: _track,
              decoration: const InputDecoration(labelText: 'رشته'),
              items: [for (final t in allowedTracks) DropdownMenuItem(value: t, child: Text(t.title))],
              onChanged: (v) => setState(() => _track = v ?? _track),
            ),
          ])),
          const SizedBox(height: 12),
          Text('ویدئوهای پایه ${_grade.title} • ${_track.title}', style: AppTextStyles.h2),
          const SizedBox(height: 8),
          if (videos.isEmpty)
            const GlassCard(padding: EdgeInsets.all(18),
              child: Text('برای این پایه و رشته هنوز ویدئویی ثبت نشده است.'))
          else
            ...videos.map((v) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(padding: const EdgeInsets.all(14), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.play_circle_outline_rounded, color: AppColors.arabic, size: 28),
                    const SizedBox(width: 10),
                    Expanded(child: Text(v.title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700))),
                    Icon(v.published ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                      color: v.published ? AppColors.success : AppColors.textMuted),
                  ]),
                  const SizedBox(height: 7),
                  Text(v.url, style: AppTextStyles.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 7),
                  Text('پایه ${v.grade ?? '—'} • ${v.track ?? '—'} • ${v.subjectId ?? 'بدون درس'} • ${v.classId ?? 'همه کلاس‌ها'}',
                    style: AppTextStyles.caption),
                ],
              )),
            )),
        ],
      ),
    );
  }

  Future<void> _add() async {
    final title = TextEditingController();
    final url = TextEditingController();
    final klass = TextEditingController();
    final role = ref.read(roleProvider);
    final teacherId = ref.read(currentTeacherIdProvider);
    final teacherMatches = ref.read(teachersProvider).where((t) => t.id == teacherId);
    final teacher = teacherMatches.isEmpty ? null : teacherMatches.first;
    final grades = role == 'teacher' ? teacherAllowedGrades(teacher) : AcademicGrade.values;
    final tracks = role == 'teacher' ? teacherAllowedTracks(teacher) : AcademicTrack.values;
    if (grades.isEmpty || tracks.isEmpty) {
      _message('پایه و رشته مجاز توسط مدیر تعیین نشده است.');
      return;
    }
    var grade = grades.contains(_grade) ? _grade : grades.first;
    var track = tracks.contains(_track) ? _track : tracks.first;
    var subjects = ref.read(curriculumProvider)
        .where((s) => s.grade == grade && s.track == track).toList();
    if (subjects.isEmpty) {
      _message('ابتدا برای این پایه و رشته، درس را در برنامه درسی ثبت کنید.');
      return;
    }
    var subjectId = subjects.first.id;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
        backgroundColor: AppColors.panel,
        title: const Text('افزودن ویدئوی آموزشی'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان ویدئو *')),
          TextField(controller: url, decoration: const InputDecoration(labelText: 'لینک ویدئو *')),
          DropdownButtonFormField<AcademicGrade>(
            value: grade,
            decoration: const InputDecoration(labelText: 'پایه *'),
            items: [for (final g in grades) DropdownMenuItem(value: g, child: Text(g.title))],
            onChanged: (v) => setDialog(() {
              grade = v ?? grade;
              subjects = ref.read(curriculumProvider)
                  .where((s) => s.grade == grade && s.track == track).toList();
              subjectId = subjects.isEmpty ? '' : subjects.first.id;
            }),
          ),
          DropdownButtonFormField<AcademicTrack>(
            value: track,
            decoration: const InputDecoration(labelText: 'رشته *'),
            items: [for (final t in tracks) DropdownMenuItem(value: t, child: Text(t.title))],
            onChanged: (v) => setDialog(() {
              track = v ?? track;
              subjects = ref.read(curriculumProvider)
                  .where((s) => s.grade == grade && s.track == track).toList();
              subjectId = subjects.isEmpty ? '' : subjects.first.id;
            }),
          ),
          DropdownButtonFormField<String>(
            value: subjects.any((s) => s.id == subjectId) ? subjectId : null,
            decoration: const InputDecoration(labelText: 'درس *'),
            items: [for (final s in subjects) DropdownMenuItem(value: s.id, child: Text(s.title))],
            onChanged: (v) => setDialog(() => subjectId = v ?? ''),
          ),
          TextField(controller: klass, decoration: const InputDecoration(labelText: 'کلاس (اختیاری)')),
          if (subjects.isEmpty)
            const Padding(padding: EdgeInsets.only(top: 8),
              child: Text('برای ترکیب انتخاب‌شده هنوز درسی وجود ندارد.')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')),
          FilledButton(onPressed: subjects.isEmpty ? null : () => Navigator.pop(ctx, true),
            child: const Text('ذخیره ویدئو')),
        ],
      )),
    );

    if (ok == true) {
      if (title.text.trim().isEmpty || url.text.trim().isEmpty || subjectId.isEmpty) {
        _message('عنوان، لینک و درس را مشخص کنید.');
      } else {
        await ref.read(videosProvider.notifier).add(
          title: title.text.trim(),
          url: url.text.trim(),
          subjectId: subjectId,
          grade: grade.number,
          track: track.id,
          classId: klass.text.trim().isEmpty ? null : klass.text.trim(),
        );
        _message('ویدئو برای پایه و رشته انتخاب‌شده ذخیره شد.');
      }
    }
    title.dispose(); url.dispose(); klass.dispose();
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }
}
