// ===== Student video library (VIP 12) =====
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/widgets/glass_card.dart';
import '../../data/models/video_item.dart';
import 'video_player_screen.dart';

class VideoLibraryScreen extends ConsumerStatefulWidget {
  const VideoLibraryScreen({super.key});
  @override
  ConsumerState<VideoLibraryScreen> createState() => _VideoLibraryScreenState();
}

class _VideoLibraryScreenState extends ConsumerState<VideoLibraryScreen> {
  int? _grade;
  String? _track;
  String _className = '';
  bool _scopeLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadStudentScope();
  }

  Future<void> _loadStudentScope() async {
    final storage = ref.read(storageProvider);
    final activeId = ref.read(activeStudentIdProvider) ??
        await storage.getActiveStudentId();
    final profiles = await storage.getStudentProfiles();
    Map<String, dynamic>? profile;
    for (final item in profiles) {
      if (item['id'] == activeId) { profile = item; break; }
    }
    if (!mounted) return;
    setState(() {
      _grade = profile?['grade'] is int ? profile!['grade'] as int : null;
      _track = profile?['track']?.toString();
      _className = (profile?['classroom'] ?? '').toString();
      _scopeLoaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final allVideos = ref.watch(videosProvider).where((v) => v.published);
    final normalizedTrack = switch ((_track ?? '').trim().toLowerCase()) {
      'تجربی' || 'علوم تجربی' || 'exp' => 'experimental',
      'ریاضی' || 'ریاضی و فیزیک' || 'mathematics' => 'math',
      'انسانی' || 'علوم انسانی' => 'humanities',
      final value => value,
    };
    final normalizedClass = _className.trim().replaceAll('ي', 'ی').replaceAll('ك', 'ک');
    final videos = (_grade == null || normalizedTrack.isEmpty)
        ? <VideoItem>[]
        : allVideos.where((v) {
            if (v.grade != _grade || (v.track ?? '').trim().toLowerCase() != normalizedTrack) return false;
            final targetClass = (v.classId ?? '').trim().replaceAll('ي', 'ی').replaceAll('ك', 'ک');
            return targetClass.isEmpty || (normalizedClass.isNotEmpty && targetClass == normalizedClass);
          }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('ویدئوهای آموزشی')),
      body: !_scopeLoaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
              children: [
                if (_grade != null && _track != null)
                  GlassCard(padding: const EdgeInsets.all(13), child: Row(children: [
                    const Icon(Icons.lock_outline_rounded, color: AppColors.blue),
                    const SizedBox(width: 9),
                    Expanded(child: Text(
                      'ویدئوهای پایه $_grade • رشته $_track${_className.isEmpty ? '' : ' • کلاس $_className'}',
                      style: AppTextStyles.caption)),
                  ])),
                if (_grade == null || _track == null || _track!.isEmpty)
                  const GlassCard(padding: EdgeInsets.all(18),
                    child: Text('پایه و رشته حساب دانش‌آموز مشخص نیست؛ برای نمایش ویدئوهای مجاز، اطلاعات پروفایل را تکمیل کنید.'))
                else if (videos.isEmpty)
                  const GlassCard(
                    padding: EdgeInsets.all(18),
                    child: Column(children: [
                      Icon(Icons.video_library_rounded, color: AppColors.textMuted, size: 40),
                      SizedBox(height: 10),
                      Text('برای پایه، رشته و کلاس شما هنوز ویدئویی منتشر نشده است.',
                        style: AppTextStyles.bodyMuted, textAlign: TextAlign.center),
                    ]),
                  )
                else
                  ...videos.map((v) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _videoCard(context, v),
                  )),
              ],
            ),
    );
  }

  Widget _videoCard(BuildContext context, VideoItem v) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 48, height: 48, alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppColors.purpleDark, AppColors.purple]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.play_arrow_rounded, color: AppColors.bg, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(v.title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
            if (v.description != null && v.description!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(v.description!, style: AppTextStyles.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ])),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 4, children: [
          if (v.subjectId != null) _chip(v.subjectId!),
          _chip('پایه ${v.grade}'),
          _chip(v.track ?? ''),
          if (v.classId != null && v.classId!.isNotEmpty) _chip(v.classId!),
        ]),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          onPressed: () => _play(context, v),
          style: FilledButton.styleFrom(backgroundColor: AppColors.purple),
          icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
          label: Text(v.isEmbeddable ? 'پخش' : 'باز کردن لینک'),
        )),
      ]),
    );
  }

  Future<void> _play(BuildContext context, VideoItem v) async {
    final uri = Uri.tryParse(v.embedUrl?.trim().isNotEmpty == true ? v.embedUrl!.trim() : v.url.trim());
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      _message(context, 'لینک ویدیو نامعتبر است.');
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => VideoPlayerScreen(video: v),
    ));
  }

  void _message(BuildContext context, String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Widget _chip(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: AppColors.blue.withOpacity(0.12),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(text, style: AppTextStyles.caption.copyWith(color: AppColors.blue)),
  );
}
