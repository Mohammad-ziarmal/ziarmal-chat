// MediaService — Phase 3 helpers for voice, photo, video and PDF
// messages: picking, voice recording, caching received media for
// offline play, and saving received photos/videos to the phone
// gallery (MediaStore, via gal).
//
// Video (Build 4): a picked video over the 10 MB cap is COMPRESSED
// on the phone first (see compressVideoForUpload) instead of being
// refused — only a video that is still over 10 MB after compression
// is refused with a Pashto message (PLAN §3).

import 'dart:io';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:video_compress/video_compress.dart';

class MediaService {
  static final _picker = ImagePicker();

  // ---------------------------------------------------------- picking

  /// Photo from camera or gallery, compressed on the phone first
  /// (max 1280 px, quality 70) so it stays under the 5 MB cap.
  static Future<File?> pickPhoto({required bool camera}) async {
    final picked = await _picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 70,
    );
    return picked == null ? null : File(picked.path);
  }

  /// Video from camera or gallery, at most 60 seconds long.
  /// The file is returned as picked; compression (if it is over
  /// the 10 MB cap) happens in [compressVideoForUpload] before
  /// the upload in ChatService.sendMedia.
  static Future<File?> pickVideo({required bool camera}) async {
    final picked = await _picker.pickVideo(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxDuration: const Duration(seconds: 60),
    );
    return picked == null ? null : File(picked.path);
  }

  /// The 10 MB video cap (same value as ChatService.maxVideoBytes).
  static const int maxVideoBytes = 10 * 1024 * 1024;

  /// Make [file] fit the 10 MB video cap, on the phone.
  /// Returns the file to upload:
  /// - the original file when it already fits (no re-encode),
  /// - a compressed copy when compression brings it under the cap
  ///   (first pass MediumQuality 960x540, second pass LowQuality
  ///   640x480 when the first pass is still too big),
  /// - null when even the strongest compression stays above the
  ///   cap — the caller then shows the 'tooLargeVideo' message.
  /// A returned compressed file is a temp file in the
  /// video_compress cache: the caller deletes it after the upload
  /// attempt. The original picked file is never deleted here
  /// (deleteOrigin stays false).
  static Future<File?> compressVideoForUpload(File file) async {
    final size = await file.length();
    if (size <= maxVideoBytes) return file;
    for (final quality in [
      VideoQuality.MediumQuality,
      VideoQuality.LowQuality,
    ]) {
      try {
        final info = await VideoCompress.compressVideo(
          file.path,
          quality: quality,
          deleteOrigin: false,
        );
        // compressVideo returns a nullable MediaInfo in 3.1.4.
        final out = info?.file;
        if (out != null && await out.exists()) {
          if (await out.length() <= maxVideoBytes) return out;
        }
      } catch (_) {
        // Compression failed at this quality — try the next one,
        // then fall through to the refusal (null).
      }
    }
    return null;
  }

  /// A PDF file (any picker: Files, Drive, Downloads…).
  /// file_picker 12.x (federated rewrite): static methods directly
  /// on FilePicker — FilePicker.platform no longer exists, and
  /// pickFiles returns List<PlatformFile> (empty when cancelled).
  static Future<File?> pickPdf() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    final path = files.isEmpty ? null : files.first.path;
    return path == null ? null : File(path);
  }

  // ---------------------------------------------------------- caching
  // Received media is cached in the app's documents folder so it
  // plays offline after the first download. One file per message.

  static Future<Directory> _mediaDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/media');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static String extensionOf(String url, {String fallback = 'bin'}) {
    final clean = url.split('?').first;
    if (!clean.contains('.')) return fallback;
    final ext = clean.split('.').last.toLowerCase();
    return ext.length <= 5 ? ext : fallback;
  }

  static Future<File> cacheFile(String messageId, String ext) async {
    final dir = await _mediaDir();
    return File('${dir.path}/$messageId.$ext');
  }

  /// Download [url] into the cache (or return the cached file).
  /// Returns null when the download fails (offline, bad URL).
  static Future<File?> ensureCached(
    String url,
    String messageId, {
    String? ext,
  }) async {
    final e = ext ?? extensionOf(url);
    final file = await cacheFile(messageId, e);
    if (await file.exists() && await file.length() > 0) return file;
    try {
      final client = HttpClient();
      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close();
      if (response.statusCode != 200) return null;
      final bytes = <int>[];
      await for (final chunk in response) {
        bytes.addAll(chunk);
      }
      await file.writeAsBytes(bytes);
      return file;
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------- gallery

  /// Save a cached [file] to the phone gallery (Photos / Movies).
  /// Returns false when gallery access is denied or the save fails.
  static Future<bool> saveToGallery(File file, {required bool isVideo}) async {
    try {
      if (!await Gal.hasAccess()) {
        if (!await Gal.requestAccess()) return false;
      }
      if (isVideo) {
        await Gal.putVideo(file.path);
      } else {
        await Gal.putImage(file.path);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---------------------------------------------------------- format

  static String formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static String formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  static String randomSuffix() =>
      '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(1 << 30)}';
}

/// Voice recording (record package, pinned 7.2.0 — see pubspec).
/// One recorder per chat screen; dispose it when the screen closes.
class VoiceRecorder {
  final AudioRecorder _recorder = AudioRecorder();

  /// True while the microphone is recording.
  Future<bool> get isRecording => _recorder.isRecording();

  /// Start recording to a temp .m4a file. Returns false when the
  /// microphone permission is denied.
  Future<bool> start() async {
    try {
      if (!await _recorder.hasPermission()) return false;
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/voice_${MediaService.randomSuffix()}.m4a';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 64000,
          sampleRate: 22050,
          numChannels: 1,
        ),
        path: path,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Stop and return the recorded file, or null if nothing was
  /// recorded. The caller deletes the file after uploading.
  Future<File?> stop() async {
    try {
      final path = await _recorder.stop();
      if (path == null) return null;
      final file = File(path);
      return await file.exists() ? file : null;
    } catch (_) {
      return null;
    }
  }

  /// Stop and throw the recording away.
  Future<void> cancel() async {
    try {
      final path = await _recorder.stop();
      if (path != null) {
        final file = File(path);
        if (await file.exists()) await file.delete();
      }
    } catch (_) {
      // Nothing to clean up.
    }
  }

  Future<void> dispose() async {
    try {
      await _recorder.dispose();
    } catch (_) {
      // Already disposed.
    }
  }
}
