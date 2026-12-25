// ===== Editable curriculum administration (VIP 12) =====
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/dana_guide.dart';
import '../../data/models/curriculum.dart';
import '../teacher/teacher_scope.dart';

class CurriculumAdminScreen extends ConsumerStatefulWidget {
  const CurriculumAdminScreen({super.key});
  @override
  ConsumerState<CurriculumAdminScreen> createState() => _CurriculumAdminScreenState();
}

class _CurriculumAdminScreenState extends ConsumerState<CurriculumAdminScreen> {
  AcademicGrade _grade = AcademicGrade.grade10;
  AcademicTrack _track = AcademicTrack.experimental;

  @override
  Widget build(BuildContext context) {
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
        .where((s) => s.grade == _grade && s.track == _track).toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('مدیریت کتاب‌ها و برنامه درسی'),
        actions: [IconButton(tooltip: 'افزودن کتاب', onPressed: _addSubject, icon: const Icon(Icons.add))],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addSubject,
        icon: const Icon(Icons.add),
        label: const Text('افزودن کتاب / درس'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 90),
        children: [
          DanaGuide(role: ref.watch(roleProvider) ?? 'school_manager', message: 'اول پایه و رشته را انتخاب کن؛ بعد کتاب، فصل و درس همان گروه را اضافه یا ویرایش کن.'),
          GlassCard(padding: const EdgeInsets.all(12), child: Column(children: [
            DropdownButtonFormField<AcademicGrade>(
              value: _grade, decoration: const InputDecoration(labelText: 'پایه'),
              items: [for (final g in allowedGrades) DropdownMenuItem(value: g, child: Text(g.title))],
              onChanged: (v) => setState(() => _grade = v ?? _grade),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<AcademicTrack>(
              value: _track, decoration: const InputDecoration(labelText: 'رشته'),
              items: [for (final t in allowedTracks) DropdownMenuItem(value: t, child: Text(t.title))],
              onChanged: (v) => setState(() => _track = v ?? _track),
            ),
          ])),
          const SizedBox(height: 14),
          Text('کتاب‌های پایه ${_grade.title} • ${_track.title}', style: AppTextStyles.h2),
          const SizedBox(height: 10),
          if (subjects.isEmpty)
            const GlassCard(padding: EdgeInsets.all(18), child: Text('برای این پایه و رشته هنوز کتابی ثبت نشده است.'))
          else
            ...subjects.map(_subjectTile),
        ],
      ),
    );
  }

  Widget _subjectTile(CurriculumSubject subject) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            if ((subject.coverImageUrl ?? '').isNotEmpty)
              ClipRRect(borderRadius: BorderRadius.circular(8), child: _coverImage(subject.coverImageUrl!))
            else
              const SizedBox(width: 58, height: 76, child: Icon(Icons.menu_book_rounded, color: AppColors.blue, size: 34)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(subject.title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
              Text(subject.textbookTitle, style: AppTextStyles.caption),
              Text('${subject.chapters.length} فصل', style: AppTextStyles.caption),
            ])),
            IconButton(tooltip: 'ویرایش مشخصات کتاب', onPressed: () => _editSubject(subject), icon: const Icon(Icons.edit_outlined)),
            IconButton(tooltip: 'حذف کتاب', onPressed: () => _archiveSubject(subject), icon: const Icon(Icons.delete_outline, color: AppColors.danger)),
          ]),
          const Divider(),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonalIcon(
              onPressed: () => context.push(
                '/admin/content?subjectId=${Uri.encodeComponent(subject.id)}',
              ),
              icon: const Icon(Icons.library_books_rounded),
              label: const Text('مدیریت محتوای همین کتاب'),
            ),
          ),
          ...subject.chapters.asMap().entries.map((entry) {
            final index = entry.key;
            final chapter = entry.value;
            return ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('فصل ${chapter.number}: ${chapter.title}'),
              subtitle: Text('${chapter.lessons.length} درس'),
              children: [
                ...chapter.lessons.asMap().entries.map((lessonEntry) => ListTile(
                  dense: true,
                  title: Text(lessonEntry.value.title),
                  subtitle: lessonEntry.value.summary == null ? null : Text(lessonEntry.value.summary!),
                  trailing: IconButton(
                    tooltip: 'حذف درس',
                    icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                    onPressed: () => _deleteLesson(subject, index, lessonEntry.key),
                  ),
                  onTap: () => _editLesson(subject, index, lessonEntry.key),
                )),
                Wrap(spacing: 8, children: [
                  TextButton.icon(onPressed: () => _addLesson(subject, index), icon: const Icon(Icons.add), label: const Text('افزودن درس')),
                  TextButton.icon(onPressed: () => _editChapter(subject, index), icon: const Icon(Icons.edit), label: const Text('ویرایش فصل')),
                  TextButton.icon(onPressed: () => _deleteChapter(subject, index), icon: const Icon(Icons.delete_outline, color: AppColors.danger), label: const Text('حذف فصل')),
                ]),
              ],
            );
          }),
          Align(alignment: Alignment.centerRight, child: TextButton.icon(
            onPressed: () => _addChapter(subject),
            icon: const Icon(Icons.add),
            label: const Text('افزودن فصل'),
          )),
        ]),
      ),
    );
  }

  Widget _coverImage(String path) {
    final file = File(path);
    if (!path.startsWith('http') && file.existsSync()) {
      return Image.file(file, width: 58, height: 76, fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SizedBox(width: 58, height: 76, child: Icon(Icons.menu_book)));
    }
    return Image.network(path, width: 58, height: 76, fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const SizedBox(width: 58, height: 76, child: Icon(Icons.menu_book)));
  }

  Future<String?> _pickCoverImage() async {
    final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: false);
    if (picked == null || picked.files.single.path == null) return null;
    final directory = await getApplicationDocumentsDirectory();
    final folder = Directory('${directory.path}/daneshyar_book_covers');
    await folder.create(recursive: true);
    final source = File(picked.files.single.path!);
    final target = File('${folder.path}/${DateTime.now().microsecondsSinceEpoch}_${picked.files.single.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')}');
    await source.copy(target.path);
    return target.path;
  }

  Color _presetColor(String style) {
    switch (style) {
      case 'biology': return AppColors.biology;
      case 'chemistry': return AppColors.chemistry;
      case 'physics': return AppColors.physics;
      case 'math': return AppColors.math;
      case 'humanities': return AppColors.persian;
      case 'literature': return AppColors.persian;
      case 'classic': return AppColors.blue;
      default:
        if (_track == AcademicTrack.experimental) return AppColors.biology;
        if (_track == AcademicTrack.math) return AppColors.math;
        return AppColors.persian;
    }
  }

  Widget _effectChoice({
    required String value,
    required String title,
    required String description,
    required IconData icon,
    required String selected,
    required Color color,
    required ValueChanged<String> onSelected,
  }) {
    final active = selected == value;
    return InkWell(
      onTap: () => onSelected(value),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: active ? color.withOpacity(.13) : AppColors.panel.withOpacity(.55),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? color : AppColors.textMuted.withOpacity(.20),
            width: active ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withOpacity(.13),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TweenAnimationBuilder<double>(
                key: ValueKey('preview_${value}_${selected == value}'),
                tween: Tween(begin: value == 'fade' ? 0.15 : 0.0, end: 1.0),
                duration: const Duration(milliseconds: 850),
                curve: Curves.easeOutBack,
                builder: (context, progress, child) {
                  final scale = value == 'scale' || value == 'pulse'
                      ? .65 + (.35 * progress) : 1.0;
                  final offset = value == 'slide'
                      ? Offset(0, (1 - progress) * 13) : Offset.zero;
                  return Opacity(
                    opacity: value == 'fade' ? progress : 1,
                    child: Transform.translate(
                      offset: offset,
                      child: Transform.scale(
                        scale: scale,
                        child: Icon(icon, color: color, size: 25),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(description, style: AppTextStyles.caption),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 13,
              height: 13,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(.65)),
              ),
            ),
            if (active) ...[
              const SizedBox(width: 7),
              Icon(Icons.check_circle_rounded, color: color, size: 19),
            ],
          ],
        ),
      ),
    );
  }

  Future<Map<String, String>?> _chooseBookPreset({
    String visualStyle = 'auto',
    String openingEffect = 'fade',
    String symbolEffect = 'none',
  }) async {
    var style = visualStyle;
    var effect = openingEffect;
    var symbols = symbolEffect;
    const effectOptions = [
      ('none', 'بدون افکت', 'کتاب بدون حرکت باز می‌شود.', Icons.crop_square_rounded),
      ('fade', 'محو و نمایان', 'کارت از شفاف به واضح تبدیل می‌شود.', Icons.blur_on_rounded),
      ('slide', 'ورود از پایین', 'کارت با حرکت نرم از پایین بالا می‌آید.', Icons.south_rounded),
      ('scale', 'بزرگ‌شدن نرم', 'کارت از اندازه کوچک به اندازه اصلی می‌رسد.', Icons.zoom_in_rounded),
      ('glow', 'درخشش رنگی', 'هاله نور با رنگ انتخابی دور کتاب ظاهر می‌شود.', Icons.light_mode_rounded),
      ('pulse', 'تپش نور زرد', 'کتاب با بزرگ‌شدن و هاله زرد باز می‌شود.', Icons.auto_awesome_rounded),
    ];
    return showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) {
          final color = _presetColor(style);
          return AlertDialog(
            backgroundColor: AppColors.panel,
            title: const Text('طراحی و افکت اختصاصی درس'),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('قالب و رنگ کتاب', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 7),
                    DropdownButtonFormField<String>(
                      value: style,
                      decoration: const InputDecoration(labelText: 'رنگ و هویت بصری'),
                      items: const [
                        DropdownMenuItem(value: 'auto', child: Text('خودکار بر اساس پایه و رشته')),
                        DropdownMenuItem(value: 'biology', child: Text('زیست و علوم زنده')),
                        DropdownMenuItem(value: 'chemistry', child: Text('شیمی و آزمایشگاه')),
                        DropdownMenuItem(value: 'physics', child: Text('فیزیک و انرژی')),
                        DropdownMenuItem(value: 'math', child: Text('ریاضی و هندسه')),
                        DropdownMenuItem(value: 'humanities', child: Text('علوم انسانی')),
                        DropdownMenuItem(value: 'literature', child: Text('ادبیات و زبان')),
                        DropdownMenuItem(value: 'classic', child: Text('کلاسیک و ساده')),
                      ],
                      onChanged: (v) => setDialog(() => style = v ?? style),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: color.withOpacity(.10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: color.withOpacity(.55)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.menu_book_rounded, color: color, size: 28),
                          const SizedBox(width: 10),
                          Expanded(child: Text('رنگ انتخابی برای جلد و افکت', style: AppTextStyles.caption)),
                          Container(width: 22, height: 22, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('افکت نمادهای شناور درس', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('این افکت مستقل از رنگ و نام درس انتخاب می‌شود و روی صفحه دانش‌آموز نمایش داده می‌شود.', style: AppTextStyles.caption),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: symbols,
                      decoration: const InputDecoration(labelText: 'افکت نمادین'),
                      items: const [
                        DropdownMenuItem(value: 'none', child: Text('بدون نماد شناور')),
                        DropdownMenuItem(value: 'math', child: Text('ریاضی • √ π ∑ × ÷')),
                        DropdownMenuItem(value: 'biology', child: Text('زیست • برگ و DNA')),
                        DropdownMenuItem(value: 'chemistry', child: Text('شیمی • مولکول و فرمول')),
                        DropdownMenuItem(value: 'physics', child: Text('فیزیک • موج و انرژی')),
                        DropdownMenuItem(value: 'logic', child: Text('منطق • نمادهای استدلال')),
                        DropdownMenuItem(value: 'geography', child: Text('جغرافیا • زمین و جهت‌ها')),
                        DropdownMenuItem(value: 'history', child: Text('تاریخ • آثار و زمان')),
                        DropdownMenuItem(value: 'economics', child: Text('اقتصاد • نمودار و درصد')),
                        DropdownMenuItem(value: 'sociology', child: Text('جامعه‌شناسی • جامعه')),
                        DropdownMenuItem(value: 'psychology', child: Text('روان‌شناسی • ذهن')),
                        DropdownMenuItem(value: 'law', child: Text('حقوق • ترازوی عدالت')),
                        DropdownMenuItem(value: 'engineering', child: Text('فنی و مهندسی • چرخ‌دنده')),
                        DropdownMenuItem(value: 'art', child: Text('هنر • نقش و قلم')),
                        DropdownMenuItem(value: 'persian', child: Text('فارسی • قلم و نوشتار')),
                        DropdownMenuItem(value: 'arabic', child: Text('عربی • نمادهای نوشتار')),
                        DropdownMenuItem(value: 'english', child: Text('انگلیسی • حروف')),
                        DropdownMenuItem(value: 'general', child: Text('عمومی • درخشش و ستاره')),
                      ],
                      onChanged: (value) => setDialog(() => symbols = value ?? symbols),
                    ),
                    const SizedBox(height: 16),
                    Text('انتخاب افکت بازشدن', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('هر گزینه پیش‌نمایش تصویری دارد؛ افکت فقط برای همین درس ذخیره می‌شود.', style: AppTextStyles.caption),
                    const SizedBox(height: 10),
                    for (final option in effectOptions)
                      _effectChoice(
                        value: option.$1,
                        title: option.$2,
                        description: option.$3,
                        icon: option.$4,
                        selected: effect,
                        color: option.$1 == 'pulse' ? AppColors.glowYellow : color,
                        onSelected: (value) => setDialog(() => effect = value),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, {
                  'visualStyle': style,
                  'openingEffect': effect,
                  'symbolEffect': symbols,
                }),
                icon: const Icon(Icons.check_rounded),
                label: const Text('ذخیره برای این درس'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<String?> _askText(String title, {String initial = '', String label = 'عنوان', int lines = 1}) async {
    final controller = TextEditingController(text: initial);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.panel,
        title: Text(title),
        content: TextField(controller: controller, autofocus: true, maxLines: lines,
          decoration: InputDecoration(labelText: label)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('ذخیره')),
        ],
      ),
    );
    controller.dispose();
    if (result == null || result.trim().isEmpty) return null;
    return result.trim();
  }

  Future<void> _addSubject() async {
    final title = await _askText('افزودن درس به پایه ${_grade.title}', label: 'نام درس');
    if (title == null || !mounted) return;
    final book = await _askText('مشخصات کتاب', initial: title, label: 'عنوان کتاب') ?? title;
    final cover = await _pickCoverImage();
    if (!mounted) return;
    final preset = await _chooseBookPreset();
    if (!mounted) return;
    final id = 'custom_${_grade.number}_${_track.id}_${DateTime.now().microsecondsSinceEpoch}';
    await ref.read(curriculumProvider.notifier).save(CurriculumSubject(
      id: id, title: title, grade: _grade, track: _track,
      textbookTitle: book, coverImageUrl: cover, verified: false,
      visualStyle: preset?['visualStyle'] ?? 'auto',
      openingEffect: preset?['openingEffect'] ?? 'fade',
      symbolEffect: preset?['symbolEffect'] ?? 'none',
    ));
  }

  Future<Map<String, Object>?> _chooseSubjectScope(CurriculumSubject subject) async {
    var grade = subject.grade;
    var track = subject.track;
    return showDialog<Map<String, Object>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          backgroundColor: AppColors.panel,
          title: const Text('تغییر پایه و رشته کتاب'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<AcademicGrade>(
                value: grade,
                decoration: const InputDecoration(labelText: 'پایه'),
                items: [for (final item in AcademicGrade.values)
                  DropdownMenuItem(value: item, child: Text(item.title))],
                onChanged: (value) => setDialog(() => grade = value ?? grade),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<AcademicTrack>(
                value: track,
                decoration: const InputDecoration(labelText: 'رشته'),
                items: [for (final item in AcademicTrack.values)
                  DropdownMenuItem(value: item, child: Text(item.title))],
                onChanged: (value) => setDialog(() => track = value ?? track),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, {'grade': grade, 'track': track}), child: const Text('ذخیره')),
          ],
        ),
      ),
    );
  }

  Future<void> _editSubject(CurriculumSubject subject) async {
    final title = await _askText('ویرایش نام درس', initial: subject.title, label: 'نام درس');
    if (title == null) return;
    final book = await _askText('ویرایش عنوان کتاب', initial: subject.textbookTitle, label: 'عنوان کتاب');
    if (book == null) return;
    final scope = await _chooseSubjectScope(subject);
    if (scope == null) return;
    final coverAction = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.panel,
        title: const Text('مدیریت تصویر جلد'),
        content: const Text('تصویر جلد را تغییر می‌دهید یا حذف می‌کنید؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, 'keep'), child: const Text('بدون تغییر')),
          TextButton(onPressed: () => Navigator.pop(ctx, 'remove'), child: const Text('حذف تصویر')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'replace'), child: const Text('انتخاب تصویر جدید')),
        ],
      ),
    );
    if (coverAction == null) return;
    final pickedCover = coverAction == 'replace' ? await _pickCoverImage() : null;
    if (coverAction == 'replace' && pickedCover == null) return;
    final cover = coverAction == 'remove'
        ? ''
        : coverAction == 'replace'
            ? pickedCover
            : subject.coverImageUrl;
    final preset = await _chooseBookPreset(
      visualStyle: subject.visualStyle,
      openingEffect: subject.openingEffect,
      symbolEffect: subject.symbolEffect,
    );
    if (!mounted) return;
    await ref.read(curriculumProvider.notifier).save(subject.copyWith(
      title: title,
      grade: scope['grade'] as AcademicGrade,
      track: scope['track'] as AcademicTrack,
      textbookTitle: book,
      coverImageUrl: cover ?? subject.coverImageUrl ?? '',
      visualStyle: preset?['visualStyle'] ?? subject.visualStyle,
      openingEffect: preset?['openingEffect'] ?? subject.openingEffect,
      symbolEffect: preset?['symbolEffect'] ?? subject.symbolEffect,
    ));
  }

  Future<void> _archiveSubject(CurriculumSubject subject) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('حذف کتاب؟'),
      content: Text('«${subject.title}» از فهرست آموزشی حذف می‌شود.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
      ],
    ));
    if (ok == true) {
      await ref.read(curriculumProvider.notifier).save(subject.copyWith(archived: true));
    }
  }

  Future<void> _addChapter(CurriculumSubject subject) async {
    final title = await _askText('افزودن فصل', label: 'عنوان فصل');
    if (title == null) return;
    final chapters = [...subject.chapters, CurriculumChapter(number: subject.chapters.length + 1, title: title)];
    await ref.read(curriculumProvider.notifier).save(subject.copyWith(chapters: chapters, verified: false));
  }

  Future<void> _editChapter(CurriculumSubject subject, int index) async {
    final old = subject.chapters[index];
    final title = await _askText('ویرایش فصل', initial: old.title, label: 'عنوان فصل');
    if (title == null) return;
    final chapters = [...subject.chapters];
    chapters[index] = CurriculumChapter(number: old.number, title: title, verified: false, lessons: old.lessons);
    await ref.read(curriculumProvider.notifier).save(subject.copyWith(chapters: chapters, verified: false));
  }

  Future<void> _deleteChapter(CurriculumSubject subject, int index) async {
    final chapters = [...subject.chapters]..removeAt(index);
    final normalized = [for (var i = 0; i < chapters.length; i++) CurriculumChapter(
      number: i + 1, title: chapters[i].title, verified: false, lessons: chapters[i].lessons)];
    await ref.read(curriculumProvider.notifier).save(subject.copyWith(chapters: normalized, verified: false));
  }

  Future<void> _addLesson(CurriculumSubject subject, int chapterIndex) async {
    final title = await _askText('افزودن درس', label: 'عنوان درس');
    if (title == null) return;
    final summary = await _askText('توضیحات درس', label: 'خلاصه یا نشانی منبع (اختیاری)', lines: 2);
    final chapters = [...subject.chapters];
    final chapter = chapters[chapterIndex];
    chapters[chapterIndex] = CurriculumChapter(
      number: chapter.number, title: chapter.title, verified: false,
      lessons: [...chapter.lessons, CurriculumLesson(title: title, summary: summary)],
    );
    await ref.read(curriculumProvider.notifier).save(subject.copyWith(chapters: chapters, verified: false));
  }

  Future<void> _editLesson(CurriculumSubject subject, int chapterIndex, int lessonIndex) async {
    final chapters = [...subject.chapters];
    final chapter = chapters[chapterIndex];
    final old = chapter.lessons[lessonIndex];
    final title = await _askText('ویرایش درس', initial: old.title, label: 'عنوان درس');
    if (title == null) return;
    final summary = await _askText('ویرایش توضیحات', initial: old.summary ?? '', label: 'خلاصه یا منبع', lines: 2);
    final lessons = [...chapter.lessons];
    lessons[lessonIndex] = CurriculumLesson(title: title, summary: summary, verified: false);
    chapters[chapterIndex] = CurriculumChapter(number: chapter.number, title: chapter.title, verified: false, lessons: lessons);
    await ref.read(curriculumProvider.notifier).save(subject.copyWith(chapters: chapters, verified: false));
  }

  Future<void> _deleteLesson(CurriculumSubject subject, int chapterIndex, int lessonIndex) async {
    final chapters = [...subject.chapters];
    final chapter = chapters[chapterIndex];
    final lessons = [...chapter.lessons]..removeAt(lessonIndex);
    chapters[chapterIndex] = CurriculumChapter(number: chapter.number, title: chapter.title, verified: false, lessons: lessons);
    await ref.read(curriculumProvider.notifier).save(subject.copyWith(chapters: chapters, verified: false));
  }
}
