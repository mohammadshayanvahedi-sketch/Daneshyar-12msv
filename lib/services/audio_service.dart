
 // ===== Audio service: local music playback =====
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

class AudioService {
  AudioService();

  final AudioPlayer _player = AudioPlayer();

  bool _initialized = false;
  bool _disposed = false;
  String? _currentPath;

  String? get currentPath => _currentPath;
  void setCurrentPath(String? path) { _currentPath = path; }
  bool get isPlaying => _player.playing;
  AudioPlayer get player => _player;

  /// Load a local audio file.
  Future<bool> setSource(String path, {String? title, String? artworkPath}) async {
    if (_disposed) return false;

    try {
      _initialized = false;

      await _player.setAudioSource(
        AudioSource.uri(
          Uri.file(path),
          tag: MediaItem(
            id: path,
            album: 'موسیقی مطالعه دانش‌یار',
            title: (title == null || title.trim().isEmpty) ? 'موسیقی انتخاب‌شده' : title,
            artUri: artworkPath == null || artworkPath.isEmpty ? null : Uri.file(artworkPath),
          ),
        ),
      );

      _currentPath = path;
      _initialized = true;

      return true;
    } catch (_) {
      _currentPath = null;
      _initialized = false;
      return false;
    }
  }

  /// Load a real queue so Android media controls can skip tracks too.
  Future<bool> setPlaylist(
    List<Map<String, dynamic>> tracks, {
    required int initialIndex,
  }) async {
    if (_disposed || tracks.isEmpty || initialIndex < 0 || initialIndex >= tracks.length) {
      return false;
    }
    try {
      _initialized = false;
      final sources = tracks.map((track) {
        final path = track['path']?.toString() ?? '';
        final title = track['title']?.toString() ?? 'آهنگ';
        final cover = track['coverPath']?.toString();
        return AudioSource.uri(
          Uri.file(path),
          tag: MediaItem(
            id: path,
            album: 'موسیقی مطالعه دانش‌یار',
            title: title,
            artUri: cover == null || cover.isEmpty ? null : Uri.file(cover),
          ),
        );
      }).toList();
      await _player.setAudioSource(
        ConcatenatingAudioSource(children: sources),
        initialIndex: initialIndex,
      );
      _currentPath = tracks[initialIndex]['path']?.toString();
      _initialized = true;
      return true;
    } catch (_) {
      _currentPath = null;
      _initialized = false;
      return false;
    }
  }

  /// Start playback.
  Future<void> play() async {
    if (_disposed || !_initialized) return;

    await _player.play();
  }

  /// Pause playback.
  Future<void> pause() async {
    if (_disposed) return;

    await _player.pause();
  }

  /// Stop playback but keep the loaded source.
  Future<void> stop() async {
    if (_disposed) return;

    await _player.pause();
    await _player.seek(Duration.zero);
  }

  /// Change volume.
  Future<void> setVolume(double v) async {
    if (_disposed) return;

    final volume = v.clamp(0.0, 1.0).toDouble();
    await _player.setVolume(volume);
  }

  Future<void> seekToNext() async {
    if (_disposed || !_initialized) return;
    await _player.seekToNext();
  }

  Future<void> seekToPrevious() async {
    if (_disposed || !_initialized) return;
    await _player.seekToPrevious();
  }

  Future<void> setShuffleModeEnabled(bool enabled) async {
    if (_disposed || !_initialized) return;
    await _player.setShuffleModeEnabled(enabled);
  }

  /// Seek to a position.
  Future<void> seek(Duration pos) async {
    if (_disposed || !_initialized) return;

    await _player.seek(pos);
  }

  /// Release audio resources.
  Future<void> dispose() async {
    if (_disposed) return;

    _disposed = true;
    _initialized = false;
    _currentPath = null;

    await _player.dispose();
  }
}
