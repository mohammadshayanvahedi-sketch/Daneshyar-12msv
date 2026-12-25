// In-app playback for direct media files and supported video embeds.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../data/models/video_item.dart';

class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({super.key, required this.video});
  final VideoItem video;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlayerController? _controller;
  WebViewController? _webController;
  String? _error;
  bool _isDirect = false;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  void _prepare() {
    final raw = widget.video.embedUrl?.trim().isNotEmpty == true
        ? widget.video.embedUrl!.trim()
        : widget.video.url.trim();
    final uri = Uri.tryParse(raw);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      _error = 'آدرس ویدئو معتبر نیست.';
      return;
    }

    final path = uri.path.toLowerCase();
    _isDirect = const ['.mp4', '.m4v', '.mov', '.webm', '.m3u8']
        .any(path.endsWith);

    if (_isDirect) {
      _controller = VideoPlayerController.networkUrl(uri)
        ..initialize().then((_) {
          if (mounted) setState(() {});
          _controller?.play();
        }).catchError((Object error) {
          if (mounted) setState(() => _error = 'این فایل ویدئویی قابل پخش نیست یا دسترسی به آن ممکن نیست.');
        });
      return;
    }

    final embed = _embedUri(uri);
    if (embed == null) {
      _error = 'این میزبان پخش داخلی استاندارد ارائه نمی‌کند. می‌توانید لینک را بیرون از برنامه باز کنید.';
      return;
    }

    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF090B18))
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (request) {
          final target = Uri.tryParse(request.url);
          if (target == null ||
              (target.scheme != 'https' && target.scheme != 'http')) {
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ))
      ..loadRequest(embed);
  }

  Uri? _embedUri(Uri source) {
    final host = source.host.toLowerCase().replaceFirst('www.', '');
    if (host.contains('youtube.com') || host == 'youtu.be' || host == 'youtube-nocookie.com') {
      String? id;
      if (host == 'youtu.be') {
        id = source.pathSegments.isEmpty ? null : source.pathSegments.first;
      } else if (source.pathSegments.isNotEmpty &&
          const ['embed', 'shorts', 'live', 'v'].contains(source.pathSegments.first)) {
        id = source.pathSegments.length > 1 ? source.pathSegments[1] : null;
      } else {
        id = source.queryParameters['v'];
      }
      if (id == null || id.isEmpty) return null;
      return Uri.https('www.youtube-nocookie.com', '/embed/$id', {
        'playsinline': '1',
        'rel': '0',
      });
    }

    if (host.contains('vimeo.com')) {
      final segments = source.pathSegments.where((part) => part.isNotEmpty).toList();
      final id = segments.isEmpty ? null : segments.last;
      if (id == null || int.tryParse(id) == null) return null;
      return Uri.https('player.vimeo.com', '/video/$id');
    }

    if (host.contains('aparat.com')) {
      final segments = source.pathSegments;
      final marker = segments.indexWhere((part) => part == 'v' || part == 'video');
      if (marker >= 0 && marker + 1 < segments.length) {
        final id = segments[marker + 1];
        return Uri.https('www.aparat.com', '/video/video/embed/videohash/$id/vt/frame');
      }
      if (source.path.contains('/video/video/embed/')) return source;
    }
    return null;
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: Text(widget.video.title), backgroundColor: AppColors.panel),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ColoredBox(
                color: Colors.black,
                child: _buildPlayer(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(widget.video.title, style: AppTextStyles.h2),
          if ((widget.video.description ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(widget.video.description!, style: AppTextStyles.bodyMuted),
          ],
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _openExternal,
            icon: const Icon(Icons.open_in_new_rounded),
            label: const Text('باز کردن ویدئو در مرورگر'),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayer() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(_error!, textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted),
        ),
      );
    }
    if (_isDirect) {
      final player = _controller;
      if (player == null || !player.value.isInitialized) {
        return const Center(child: CircularProgressIndicator());
      }
      return Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Center(child: AspectRatio(
            aspectRatio: player.value.aspectRatio == 0 ? 16 / 9 : player.value.aspectRatio,
            child: VideoPlayer(player),
          )),
          VideoProgressIndicator(player, allowScrubbing: true,
              colors: const VideoProgressColors(
                playedColor: AppColors.purple,
                bufferedColor: Colors.white38,
                backgroundColor: Colors.white12,
              )),
          Positioned(
            bottom: 18,
            child: IconButton.filled(
              onPressed: () => setState(() {
                player.value.isPlaying ? player.pause() : player.play();
              }),
              icon: Icon(player.value.isPlaying ? Icons.pause : Icons.play_arrow),
            ),
          ),
        ],
      );
    }
    final web = _webController;
    if (web == null) return const Center(child: CircularProgressIndicator());
    return WebViewWidget(controller: web);
  }

  Future<void> _openExternal() async {
    final uri = Uri.tryParse(widget.video.url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
