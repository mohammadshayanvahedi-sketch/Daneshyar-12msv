// ===== Music screen: user picks a local audio file, plays in background =====
// Music defaults to OFF. The user must explicitly pick a file and press play.
// No copyrighted audio is bundled; user supplies their own.
import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../app/providers.dart';
import '../../services/storage_service.dart';
import '../../services/audio_service.dart';

final audioProvider = Provider<AudioService>((ref) => AudioService());

final musicVolumeProvider = StateNotifierProvider<MusicVolumeNotifier, double>((ref) {
  ref.watch(activeStudentIdProvider);
  return MusicVolumeNotifier(ref.watch(storageProvider));
});

class MusicVolumeNotifier extends StateNotifier<double> {
  MusicVolumeNotifier(this._storage) : super(0.6) {
    _load();
  }
  final StorageService _storage;

  Future<void> _load() async {
    state = await _storage.getMusicVolume();
  }

  Future<void> set(double v) async {
    state = v;
    await _storage.setMusicVolume(v);
  }
}

final musicMetaProvider =
    StateNotifierProvider<MusicMetaNotifier, ({String? path, String? title, String? coverPath})>((ref) {
  ref.watch(activeStudentIdProvider);
  return MusicMetaNotifier(ref.watch(storageProvider));
});

class MusicMetaNotifier extends StateNotifier<({String? path, String? title, String? coverPath})> {
  MusicMetaNotifier(this._storage) : super((path: null, title: null, coverPath: null)) {
    _load();
  }
  final StorageService _storage;

  Future<void> _load() async {
    final p = await _storage.getMusicPath();
    final t = await _storage.getMusicTitle();
    final cover = await _storage.getMusicCoverPath();
    state = (path: p, title: t, coverPath: cover);
  }

  Future<void> set(String? path, String? title, {String? coverPath}) async {
    await _storage.setMusicPath(path);
    await _storage.setMusicTitle(title);
    await _storage.setMusicCoverPath(coverPath);
    state = (path: path, title: title, coverPath: coverPath);
  }
}

class MusicScreen extends ConsumerStatefulWidget {
  const MusicScreen({super.key, this.showBackButton = false});
  final bool showBackButton;

  @override
  ConsumerState<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends ConsumerState<MusicScreen> {
  bool _playing = false;
  bool _loading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  StreamSubscription<bool>? _playSub;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<int?>? _indexSub;
  List<Map<String, dynamic>> _playlists = [];
  bool _shuffle = false;
  int _playlistIndex = -1;
  int _activePlaylistIndex = -1;

  @override
  void initState() {
    super.initState();
    _loadPlaylists();
  }

  Future<void> _loadPlaylists() async {
    final rows = await ref.read(storageProvider).getMusicPlaylists();
    if (mounted) setState(() => _playlists = rows);
  }

  Future<void> _savePlaylists() async {
    await ref.read(storageProvider).setMusicPlaylists(_playlists);
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    _playSub?.cancel();
    _stateSub?.cancel();
    _indexSub?.cancel();
    super.dispose();
  }

  void _attachStreams(AudioService svc) {
    _posSub?.cancel();
    _durSub?.cancel();
    _playSub?.cancel();
    _stateSub?.cancel();
    _indexSub?.cancel();
    _indexSub = svc.player.currentIndexStream.listen((index) async {
      if (index == null || _activePlaylistIndex < 0 || _activePlaylistIndex >= _playlists.length) return;
      final tracks = List<Map<String, dynamic>>.from(
        _playlists[_activePlaylistIndex]['tracks'] as List? ?? const [],
      );
      if (index < 0 || index >= tracks.length) return;
      final track = tracks[index];
      svc.setCurrentPath(track['path']?.toString());
      await ref.read(musicMetaProvider.notifier).set(
        track['path']?.toString(),
        track['title']?.toString(),
        coverPath: track['coverPath']?.toString(),
      );
      if (mounted) setState(() => _playlistIndex = index);
    });
    _stateSub = svc.player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) _nextTrack();
    });
    _posSub = svc.player.positionStream.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _durSub = svc.player.durationStream.listen((d) {
      if (mounted && d != null) setState(() => _duration = d);
    });
    _playSub = svc.player.playingStream.listen((p) {
      if (mounted) setState(() => _playing = p);
    });
  }

  Future<void> _pickFile() async {
    setState(() => _loading = true);
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.audio);
      if (result == null || result.files.single.path == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('هیچ فایلی انتخاب نشد.')),
          );
        }
        return;
      }
      final path = result.files.single.path!;
      final title = result.files.single.name;
      final svc = ref.read(audioProvider);
      final ok = await svc.setSource(path, title: title);
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('بارگذاری فایل صوتی ناموفق بود.')),
          );
        }
        return;
      }
      final vol = ref.read(musicVolumeProvider);
      await svc.setVolume(vol);
      await ref.read(musicMetaProvider.notifier).set(path, title);
      _attachStreams(svc);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا در انتخاب فایل: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickCover() async {
    final meta = ref.read(musicMetaProvider);
    if (meta.path == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ابتدا یک فایل موسیقی انتخاب کن.')),
      );
      return;
    }
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result == null || result.files.single.path == null) return;
    final artworkPath = result.files.single.path!;
    final svc = ref.read(audioProvider);
    final wasPlaying = svc.isPlaying;
    if (_activePlaylistIndex >= 0 && _activePlaylistIndex < _playlists.length &&
        _playlistIndex >= 0) {
      final rows = [..._playlists];
      final playlist = rows[_activePlaylistIndex];
      final tracks = List<Map<String, dynamic>>.from(
        playlist['tracks'] as List? ?? const [],
      );
      if (_playlistIndex < tracks.length) {
        tracks[_playlistIndex] = {...tracks[_playlistIndex], 'coverPath': artworkPath};
        rows[_activePlaylistIndex] = {...playlist, 'tracks': tracks};
        setState(() => _playlists = rows);
        await _savePlaylists();
        final loaded = await svc.setPlaylist(tracks, initialIndex: _playlistIndex);
        if (!loaded) return;
        svc.setCurrentPath(meta.path);
        await ref.read(musicMetaProvider.notifier).set(
          meta.path, meta.title, coverPath: artworkPath,
        );
        if (wasPlaying) await svc.play();
        _attachStreams(svc);
        return;
      }
    }
    if (wasPlaying) await svc.pause();
    final loaded = await svc.setSource(
      meta.path!,
      title: meta.title,
      artworkPath: artworkPath,
    );
    if (!loaded) return;
    await ref.read(musicMetaProvider.notifier).set(
      meta.path,
      meta.title,
      coverPath: artworkPath,
    );
    if (wasPlaying) await svc.play();
  }

  Future<void> _togglePlay() async {
    final meta = ref.read(musicMetaProvider);
    final svc = ref.read(audioProvider);
    if (meta.path == null) {
      await _pickFile();
      return;
    }
    if (meta.path != svc.currentPath) {
      final ok = await svc.setSource(meta.path!, title: meta.title, artworkPath: meta.coverPath);
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('فایل صوتی قابل پخش نیست.')),
          );
        }
        return;
      }
      final vol = ref.read(musicVolumeProvider);
      await svc.setVolume(vol);
      _attachStreams(svc);
    }
    if (_playing) {
      await svc.pause();
    } else {
      await svc.play();
    }
  }

  Future<void> _stop() async {
    final svc = ref.read(audioProvider);
    await svc.stop();
    if (mounted) setState(() => _playing = false);
  }

  Future<void> _clear() async {
    await _stop();
    await ref.read(musicMetaProvider.notifier).set(null, null, coverPath: null);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('فایل موسیقی حذف شد.')),
      );
    }
  }

  Future<void> _createPlaylist() async {
    final name = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.panel,
        title: const Text('ساخت پلی‌لیست'),
        content: TextField(controller: name, autofocus: true,
          decoration: const InputDecoration(labelText: 'نام پلی‌لیست')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ساخت')),
        ],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      setState(() => _playlists = [..._playlists, {
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'name': name.text.trim(),
        'tracks': <Map<String, dynamic>>[],
      }]);
      await _savePlaylists();
    }
    name.dispose();
  }

  Future<void> _addTrackToPlaylist(int index) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (result == null || result.files.single.path == null) return;
    final file = result.files.single;
    final rows = [..._playlists];
    final tracks = List<Map<String, dynamic>>.from(rows[index]['tracks'] as List? ?? const []);
    tracks.add({'path': file.path!, 'title': file.name, 'coverPath': null});
    rows[index] = {...rows[index], 'tracks': tracks};
    setState(() => _playlists = rows);
    await _savePlaylists();
  }

  Future<void> _playTrack(Map<String, dynamic> track, int index, {int? playlistIndex}) async {
    final path = track['path']?.toString() ?? '';
    if (path.isEmpty || !File(path).existsSync()) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('فایل این آهنگ پیدا نشد؛ ممکن است از دستگاه حذف شده باشد.')),
      );
      return;
    }
    if (playlistIndex != null) _activePlaylistIndex = playlistIndex;
    if (_activePlaylistIndex < 0 || _activePlaylistIndex >= _playlists.length) return;
    final tracks = List<Map<String, dynamic>>.from(
      _playlists[_activePlaylistIndex]['tracks'] as List? ?? const [],
    );
    if (index < 0 || index >= tracks.length) return;
    setState(() { _playlistIndex = index; _loading = true; });
    final svc = ref.read(audioProvider);
    final ok = await svc.setPlaylist(tracks, initialIndex: index);
    if (!ok) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    await svc.setVolume(ref.read(musicVolumeProvider));
    await svc.play();
    await ref.read(musicMetaProvider.notifier).set(
      path, track['title']?.toString(),
      coverPath: track['coverPath']?.toString(),
    );
    _attachStreams(svc);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _nextTrack({bool previous = false}) async {
    if (_playlists.isEmpty || _playlistIndex < 0) return;
    if (_activePlaylistIndex < 0 || _activePlaylistIndex >= _playlists.length) return;
    final playlist = _playlists[_activePlaylistIndex];
    final tracks = List<Map<String, dynamic>>.from(playlist['tracks'] as List? ?? const []);
    if (tracks.isEmpty) return;
    await ref.read(audioProvider).setShuffleModeEnabled(_shuffle);
    if (previous) {
      await ref.read(audioProvider).seekToPrevious();
    } else {
      await ref.read(audioProvider).seekToNext();
    }
  }

  Future<void> _showPlaylist(int index) async {
    final rows = [..._playlists];
    final playlist = rows[index];
    final tracks = List<Map<String, dynamic>>.from(playlist['tracks'] as List? ?? const []);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.panel,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(playlist['name']?.toString() ?? 'پلی‌لیست', style: AppTextStyles.h2)),
              IconButton(onPressed: () async { await _addTrackToPlaylist(index); if (ctx.mounted) Navigator.pop(ctx); },
                icon: const Icon(Icons.add_circle_outline)),
            ]),
            if (tracks.isEmpty)
              const Padding(padding: EdgeInsets.all(24), child: Text('هنوز آهنگی به این پلی‌لیست اضافه نشده است.'))
            else
              Flexible(child: ListView.builder(
                shrinkWrap: true,
                itemCount: tracks.length,
                itemBuilder: (_, i) {
                  final cover = tracks[i]['coverPath']?.toString();
                  final active = _activePlaylistIndex == index && _playlistIndex == i;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 7),
                    decoration: BoxDecoration(
                      color: active ? AppColors.purple.withOpacity(.13) : AppColors.bgAlt.withOpacity(.55),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: active ? AppColors.purple.withOpacity(.55) : AppColors.stroke),
                    ),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: cover != null && File(cover).existsSync()
                            ? Image.file(File(cover), width: 42, height: 42, fit: BoxFit.cover)
                            : Container(width: 42, height: 42, color: AppColors.blue.withOpacity(.12),
                                alignment: Alignment.center,
                                child: Icon(active ? Icons.graphic_eq_rounded : Icons.music_note_rounded,
                                    color: active ? AppColors.purple : AppColors.blue)),
                      ),
                      title: Text(tracks[i]['title']?.toString() ?? 'آهنگ', maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(active ? 'در حال پخش' : 'آماده پخش', style: AppTextStyles.caption),
                      trailing: Icon(active ? Icons.equalizer_rounded : Icons.play_circle_outline_rounded,
                          color: active ? AppColors.purple : AppColors.blue),
                      onTap: () { Navigator.pop(ctx); _playTrack(tracks[i], i, playlistIndex: index); },
                    ),
                  );
                },
              )),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: () { setState(() => _shuffle = !_shuffle); ref.read(audioProvider).setShuffleModeEnabled(_shuffle); },
                icon: Icon(_shuffle ? Icons.shuffle_on_rounded : Icons.shuffle_rounded),
                label: Text(_shuffle ? 'پخش تصادفی روشن' : 'پخش تصادفی'),
              )),
              const SizedBox(width: 8),
              IconButton(onPressed: () async {
                rows.removeAt(index);
                setState(() => _playlists = rows);
                await _savePlaylists();
                if (ctx.mounted) Navigator.pop(ctx);
              }, icon: const Icon(Icons.delete_outline, color: AppColors.danger)),
            ]),
          ]),
        ),
      ),
    );
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final meta = ref.watch(musicMetaProvider);
    final volume = ref.watch(musicVolumeProvider);
    final animations = ref.watch(animationsProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('موسیقی مطالعه'), automaticallyImplyLeading: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(16),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                AppColors.arabic.withOpacity(0.18),
                AppColors.panel,
              ],
            ),
            borderColor: AppColors.arabic.withOpacity(0.30),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: animations ? const Duration(milliseconds: 450) : Duration.zero,
                  curve: Curves.easeInOut,
                  width: 100, height: 100,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppColors.purple, AppColors.blue]),
                    borderRadius: BorderRadius.circular(_playing ? 50 : 30),
                    boxShadow: _playing ? [BoxShadow(color: AppColors.purple.withOpacity(.35), blurRadius: 24, spreadRadius: 3)] : const [],
                  ),
                  child: meta.coverPath != null && File(meta.coverPath!).existsSync()
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(26),
                          child: Image.file(File(meta.coverPath!), fit: BoxFit.cover,
                            width: 100, height: 100,
                            errorBuilder: (_, __, ___) => const Icon(Icons.music_note_rounded, color: AppColors.bg, size: 48)),
                        )
                      : AnimatedRotation(
                          turns: _playing ? .25 : 0,
                          duration: animations ? const Duration(milliseconds: 450) : Duration.zero,
                          child: Icon(
                            _playing ? Icons.graphic_eq_rounded : Icons.music_note_rounded,
                            color: AppColors.bg, size: 48,
                          ),
                        ),
                ),
                const SizedBox(height: 16),
                Text(
                  meta.title ?? 'فایلی انتخاب نشده',
                  style: AppTextStyles.h2,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  meta.path != null ? 'آماده برای پخش' : 'یک فایل صوتی از دستگاهت انتخاب کن',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 22),
                if (meta.path != null && _duration > Duration.zero) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmt(_position), style: AppTextStyles.caption),
                      Text(_fmt(_duration), style: AppTextStyles.caption),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Slider(
                    value: _duration.inMilliseconds <= 0
                        ? 0
                        : _position.inMilliseconds.clamp(0, _duration.inMilliseconds).toDouble(),
                    min: 0,
                    max: _duration.inMilliseconds <= 0 ? 1 : _duration.inMilliseconds.toDouble(),
                    activeColor: AppColors.blue,
                    inactiveColor: AppColors.bgAlt,
                    onChanged: _duration <= Duration.zero ? null : (value) {
                      setState(() => _position = Duration(milliseconds: value.round()));
                    },
                    onChangeEnd: (value) => ref.read(audioProvider).seek(
                      Duration(milliseconds: value.round()),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                TextButton.icon(
                  onPressed: _pickCover,
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('انتخاب تصویر جلد آهنگ'),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.outlined(
                      onPressed: _loading ? null : _pickFile,
                      icon: const Icon(Icons.folder_open_rounded, color: AppColors.blue),
                      style: IconButton.styleFrom(
                        side: const BorderSide(color: AppColors.stroke),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.all(12),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: _loading ? null : _togglePlay,
                      child: Container(
                        width: 64, height: 64,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [AppColors.purple, AppColors.blue]),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.purple.withOpacity(0.35),
                              blurRadius: 16, offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: _loading
                            ? const SizedBox(
                                width: 22, height: 22,
                                child: CircularProgressIndicator(color: AppColors.bg, strokeWidth: 2),
                              )
                            : Icon(
                                _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                color: AppColors.bg, size: 36,
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton.outlined(
                      onPressed: _stop,
                      icon: const Icon(Icons.stop_rounded, color: AppColors.danger),
                      style: IconButton.styleFrom(
                        side: const BorderSide(color: AppColors.stroke),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.all(12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.queue_music_rounded, color: AppColors.purple),
                const SizedBox(width: 8),
                Expanded(child: Text('پلی‌لیست‌های من', style: AppTextStyles.h2)),
                IconButton(onPressed: _createPlaylist, icon: const Icon(Icons.add_circle_outline)),
              ]),
              if (_playlists.isEmpty)
                Text('پلی‌لیست بساز و آهنگ‌هایت را به آن اضافه کن.', style: AppTextStyles.caption)
              else
                ..._playlists.asMap().entries.map((entry) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.queue_music_rounded, color: AppColors.blue),
                  title: Text(entry.value['name']?.toString() ?? 'پلی‌لیست'),
                  subtitle: Text('${(entry.value['tracks'] as List? ?? const []).length} آهنگ'),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () => _showPlaylist(entry.key),
                )),
              if (_playlistIndex >= 0) Row(children: [
                IconButton(onPressed: () => _nextTrack(previous: true), icon: const Icon(Icons.skip_previous_rounded)),
                IconButton(onPressed: () => _nextTrack(), icon: const Icon(Icons.skip_next_rounded)),
                IconButton(onPressed: () { setState(() => _shuffle = !_shuffle); ref.read(audioProvider).setShuffleModeEnabled(_shuffle); },
                  icon: Icon(Icons.shuffle_rounded, color: _shuffle ? AppColors.blue : AppColors.textMuted)),
                Text(_shuffle ? 'تصادفی روشن' : 'تصادفی خاموش', style: AppTextStyles.caption),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.volume_up_rounded, color: AppColors.blue),
                    const SizedBox(width: 8),
                    Text('صدا', style: AppTextStyles.h2),
                    const Spacer(),
                    Text('${(volume * 100).round()}٪', style: AppTextStyles.bodyMuted),
                  ],
                ),
                const SizedBox(height: 10),
                Slider(
                  value: volume,
                  min: 0, max: 1,
                  activeColor: AppColors.purple,
                  inactiveColor: AppColors.bgAlt,
                  onChanged: (v) async {
                    await ref.read(musicVolumeProvider.notifier).set(v);
                    await ref.read(audioProvider).setVolume(v);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (meta.path != null)
            GlassButton(
              label: 'حذف فایل انتخاب‌شده',
              icon: Icons.delete_outline_rounded,
              color1: AppColors.danger,
              color2: AppColors.danger,
              textColor: Colors.white,
              onPressed: _clear,
            ),
          const SizedBox(height: 18),
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: AppColors.blue, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'هیچ آهنگ دارای حق نشر داخل پروژه قرار ندارد. موسیقی پیش‌فرض خاموش است و فقط وقتی تو دکمه پخش را بزنی پخش می‌شود.',
                    style: AppTextStyles.caption.copyWith(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
