// Full-screen viewers for received media (Phase 3).
// Both let the user save the file to the phone gallery
// (MediaStore) — the Phase 3 gallery-save requirement.
// Files are cached in the app folder first, so a saved file and
// a replayed video both work offline after the first download.

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/media_service.dart';

/// Full-screen photo viewer with a "save to gallery" button.
class ImageViewerScreen extends StatelessWidget {
  const ImageViewerScreen({super.key, required this.message});

  final ChatMessage message;

  Future<void> _save(BuildContext context) async {
    final url = message.mediaUrl;
    if (url == null) return;
    final file = await MediaService.ensureCached(url, message.id);
    if (file == null) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'downloadFailed'))),
      );
      return;
    }
    final ok = await MediaService.saveToGallery(file, isVideo: false);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tr(context, ok ? 'savedToGallery' : 'saveFailed'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = message.mediaUrl ?? '';
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: tr(context, 'saveToGallery'),
            onPressed: () => _save(context),
          ),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          child: CachedNetworkImage(
            imageUrl: url,
            placeholder: (context, url) =>
                const CircularProgressIndicator(color: Colors.white),
            errorWidget: (context, url, error) =>
                const Icon(Icons.broken_image, color: Colors.white, size: 64),
          ),
        ),
      ),
    );
  }
}

/// Video player screen: downloads (caches) the video on open so
/// it replays offline, plays it, and offers "save to gallery".
class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({super.key, required this.message});

  final ChatMessage message;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlayerController? _controller;
  bool _loading = true;
  String? _error;
  File? _cachedFile;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final url = widget.message.mediaUrl;
    if (url == null) {
      setState(() {
        _loading = false;
        _error = 'downloadFailed';
      });
      return;
    }
    final file = await MediaService.ensureCached(url, widget.message.id);
    if (!mounted) return;
    if (file == null) {
      setState(() {
        _loading = false;
        _error = 'downloadFailed';
      });
      return;
    }
    final controller = VideoPlayerController.file(file);
    try {
      await controller.initialize();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'downloadFailed';
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _controller = controller;
      _cachedFile = file;
      _loading = false;
    });
    controller.play();
  }

  Future<void> _save() async {
    final file = _cachedFile;
    if (file == null) return;
    final ok = await MediaService.saveToGallery(file, isVideo: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr(context, ok ? 'savedToGallery' : 'saveFailed')),
      ),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: tr(context, 'saveToGallery'),
            onPressed: _cachedFile == null ? null : _save,
          ),
        ],
      ),
      body: Center(
        child: _loading
            ? const CircularProgressIndicator(color: Colors.white)
            : _error != null
                ? Text(
                    tr(context, _error!),
                    style: const TextStyle(color: Colors.white),
                  )
                : controller == null
                    ? const SizedBox.shrink()
                    : AspectRatio(
                        aspectRatio: controller.value.aspectRatio,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            VideoPlayer(controller),
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  controller.value.isPlaying
                                      ? controller.pause()
                                      : controller.play();
                                });
                              },
                              child: Container(
                                color: Colors.transparent,
                                child: Icon(
                                  controller.value.isPlaying
                                      ? Icons.pause_circle_filled
                                      : Icons.play_circle_filled,
                                  size: 64,
                                  color: Colors.white.withOpacity(0.85),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
      ),
      floatingActionButton: controller == null
          ? null
          : FloatingActionButton(
              onPressed: () {
                setState(() {
                  controller.value.isPlaying
                      ? controller.pause()
                      : controller.play();
                });
              },
              child: Icon(
                controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
              ),
            ),
    );
  }
}
