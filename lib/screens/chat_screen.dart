// One chat — message list + text send, live via Realtime.
// Phase 3: media messages — voice (record/send/play), photo,
// video and PDF via the 'chat-media' bucket; received photos and
// videos can be saved to the phone gallery; received media is
// cached so it plays offline after the first download.
// Read ticks: a message I sent shows ✓✓ when the other member's
// last_read_message_id has reached it (Phase 2).

import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/chat_service.dart';
import '../services/media_service.dart';
import '../services/store.dart';
import '../theme.dart';
import 'forward_picker_screen.dart';
import 'media_viewer_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.chat});

  final ChatItem chat;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  List<ChatMessage> _messages = [];
  List<ChatMember> _members = [];
  bool _loading = true;
  String? _error;
  RealtimeChannel? _channel;
  final _input = TextEditingController();
  final _scroll = ScrollController();

  // Phase 3 — voice recording + media sending state.
  final _recorder = VoiceRecorder();
  bool _isRecording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  bool _sendingMedia = false;

  // Build 5 — reply, in-chat search, typing indicator.
  ChatMessage? _replyTo;
  bool _searching = false;
  String _searchQuery = '';
  final _searchController = TextEditingController();
  RealtimeChannel? _typingChannel;
  String? _typingName;
  Timer? _typingTimer;
  DateTime? _lastTypingSent;

  String get _uid => context.read<AppState>().userId ?? '';

  String get _title {
    if (widget.chat.isGroup) return widget.chat.title ?? '';
    return widget.chat.otherProfile?.displayName ?? '';
  }

  @override
  void initState() {
    super.initState();
    _load();
    _subscribeTyping();
  }

  Future<void> _load() async {
    try {
      final messages = await ChatService.fetchMessages(widget.chat.id);
      final members = await ChatService.fetchMembers(widget.chat.id);
      if (!mounted) return;
      setState(() {
        _messages = messages;
        _members = members;
        _loading = false;
      });
      _subscribe();
      _jumpToBottom();
      if (messages.isNotEmpty) {
        // Opening the chat marks its newest message read.
        await ChatService.markRead(widget.chat.id, messages.last.id);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = tr(context, 'sendFailed');
      });
    }
  }

  void _subscribe() {
    _channel = ChatService.subscribeToChat(widget.chat.id, (message) {
      if (!mounted) return;
      if (_messages.any((m) => m.id == message.id)) return;
      setState(() => _messages.add(message));
      _jumpToBottom();
      // A message that arrives while I am looking at the chat is read.
      ChatService.markRead(widget.chat.id, message.id);
    });
  }

  // ---------------------------------------------------------- typing
  // Build 5, my choice: "X is typing…" via a Realtime broadcast
  // channel (no schema change). Everything is wrapped so a
  // broadcast failure can never break the chat itself.
  void _subscribeTyping() {
    try {
      final client = Supabase.instance.client;
      _typingChannel = client.channel('typing-${widget.chat.id}');
      _typingChannel!.onBroadcast(
        event: 'typing',
        callback: (payload) {
          final sender = payload['user_id'] as String?;
          if (sender == null || sender == _uid || !mounted) return;
          final name = payload['name'] as String? ?? '';
          setState(() => _typingName = name);
          _typingTimer?.cancel();
          _typingTimer = Timer(const Duration(seconds: 3), () {
            if (mounted) setState(() => _typingName = null);
          });
        },
      );
      _typingChannel!.subscribe();
    } catch (_) {
      _typingChannel = null;
    }
  }

  /// Tell the other side I am typing (throttled to one
  /// broadcast per 2.5 s).
  void _sendTyping() {
    final now = DateTime.now();
    if (_lastTypingSent != null &&
        now.difference(_lastTypingSent!).inMilliseconds < 2500) {
      return;
    }
    _lastTypingSent = now;
    try {
      final name = context.read<AppState>().profile?.displayName ?? '';
      _typingChannel
          ?.sendBroadcastMessage(
            event: 'typing',
            payload: {'user_id': _uid, 'name': name},
          )
          .catchError((_) {});
    } catch (_) {
      // Typing is a nicety — never let it break sending.
    }
  }

  void _jumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    // Build 5, my choice — reply: the sent text carries a
    // one-line quote («↩ name: original») that the bubble
    // renderer shows as a quote card. No schema change needed,
    // and older builds still read it as plain text.
    String body = text;
    final replyTo = _replyTo;
    if (replyTo != null) {
      final ps = context.read<AppState>().isPashto;
      final senderName = replyTo.senderId == _uid
          ? Strings.t('you', ps)
          : (_members
                  .where((m) => m.userId == replyTo.senderId)
                  .firstOrNull
                  ?.profile
                  ?.displayName ??
              '');
      final quoted = replyTo.isText
          ? (replyTo.body ?? '')
          : replyTo.preview(ps);
      final oneLine =
          quoted.replaceAll('\n', ' ').trim();
      final short =
          oneLine.length > 80 ? '${oneLine.substring(0, 80)}…' : oneLine;
      body = '↩ $senderName: $short\n$text';
      setState(() => _replyTo = null);
    }
    try {
      final sent = await ChatService.sendText(widget.chat.id, body);
      // The Realtime subscription will also deliver it; the
      // duplicate check in the callback keeps one copy.
      if (!mounted) return;
      if (!_messages.any((m) => m.id == sent.id)) {
        setState(() => _messages.add(sent));
      }
      _jumpToBottom();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'sendFailed'))),
      );
    }
  }

  // ---------------------------------------------------------- media

  void _showSnack(String key) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr(context, key))),
    );
  }

  /// Upload [file] as a [kind] message and add it to the list.
  /// A file above its cap is refused by ChatService with
  /// [MediaTooLargeError] — the UI shows the Pashto message.
  /// Only voice temp files are deleted afterwards: a picked PDF
  /// is the user's original file and must never be deleted.
  Future<void> _sendMediaFile(
    File file,
    String kind, {
    int? durationSec,
    required String fileName,
  }) async {
    setState(() => _sendingMedia = true);
    try {
      final sent = await ChatService.sendMedia(
        chatId: widget.chat.id,
        file: file,
        kind: kind,
        fileName: fileName,
        durationSec: durationSec,
      );
      if (!mounted) return;
      if (!_messages.any((m) => m.id == sent.id)) {
        setState(() => _messages.add(sent));
      }
      _jumpToBottom();
    } on MediaTooLargeError catch (e) {
      if (!mounted) return;
      final key = switch (e.kind) {
        'video' => 'tooLargeVideo',
        'pdf' => 'tooLargePdf',
        'image' => 'tooLargePhoto',
        _ => 'sendFailed',
      };
      _showSnack(key);
    } catch (_) {
      if (!mounted) return;
      _showSnack('sendFailed');
    } finally {
      if (mounted) setState(() => _sendingMedia = false);
      if (kind == 'voice') {
        try {
          if (await file.exists()) await file.delete();
        } catch (_) {
          // Temp file already gone.
        }
      }
    }
  }

  static String _baseName(String path) => path.split('/').last;

  Future<void> _pickPhoto({required bool camera}) async {
    final file = await MediaService.pickPhoto(camera: camera);
    if (file == null) return;
    await _sendMediaFile(file, 'image', fileName: _baseName(file.path));
  }

  Future<void> _pickVideo() async {
    final picked = await MediaService.pickVideo(camera: false);
    if (picked == null) return;
    // A video over the 10 MB cap is compressed on the phone first
    // (Build 4) instead of being refused. Compression can take
    // a while, so the progress bar shows and a "preparing video"
    // message appears; a video still over 10 MB after compression
    // is refused with the 'tooLargeVideo' message.
    setState(() => _sendingMedia = true);
    _showSnack('compressingVideo');
    File? toSend;
    try {
      toSend = await MediaService.compressVideoForUpload(picked);
    } catch (_) {
      toSend = null;
    }
    if (toSend == null) {
      if (mounted) {
        setState(() => _sendingMedia = false);
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
      _showSnack('tooLargeVideo');
      return;
    }
    // A compressed file is a temp file in the video_compress
    // cache — delete it after the upload attempt. The original
    // picked file is the user's file and is never deleted.
    final isCompressed = toSend.path != picked.path;
    if (mounted) ScaffoldMessenger.of(context).hideCurrentSnackBar();
    try {
      await _sendMediaFile(toSend, 'video', fileName: _baseName(toSend.path));
    } finally {
      if (isCompressed) {
        try {
          if (await toSend.exists()) await toSend.delete();
        } catch (_) {
          // Temp file already gone.
        }
      }
    }
  }

  Future<void> _pickPdf() async {
    final file = await MediaService.pickPdf();
    if (file == null) return;
    await _sendMediaFile(file, 'pdf', fileName: _baseName(file.path));
  }

  void _showAttachSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: Text(tr(context, 'takePhoto')),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickPhoto(camera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(tr(context, 'pickFromGallery')),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickPhoto(camera: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: Text(tr(context, 'attachVideo')),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickVideo();
              },
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: Text(tr(context, 'attachPdf')),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickPdf();
              },
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------- voice

  Future<void> _startRecording() async {
    final ok = await _recorder.start();
    if (!ok) {
      if (!mounted) return;
      _showSnack('micDenied');
      return;
    }
    setState(() {
      _isRecording = true;
      _recordSeconds = 0;
    });
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _recordSeconds++);
      // Voice messages are capped at 5 minutes.
      if (_recordSeconds >= 300) _stopRecordingAndSend();
    });
  }

  Future<void> _stopRecordingAndSend() async {
    _recordTimer?.cancel();
    final seconds = _recordSeconds;
    setState(() => _isRecording = false);
    final file = await _recorder.stop();
    if (file == null || seconds < 1) {
      if (file != null) {
        try {
          await file.delete();
        } catch (_) {}
      }
      return;
    }
    await _sendMediaFile(
      file,
      'voice',
      durationSec: seconds,
      fileName: 'voice_${MediaService.randomSuffix()}.m4a',
    );
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    setState(() => _isRecording = false);
    await _recorder.cancel();
  }

  // ---------------------------------------------------------- open/save

  /// Save a received photo/video to the phone gallery.
  Future<void> _quickSave(ChatMessage message) async {
    final url = message.mediaUrl;
    if (url == null) return;
    final isVideo = message.kind == 'video';
    final file = await MediaService.ensureCached(url, message.id);
    if (file == null) {
      if (!mounted) return;
      _showSnack('downloadFailed');
      return;
    }
    final ok = await MediaService.saveToGallery(file, isVideo: isVideo);
    if (!mounted) return;
    _showSnack(ok ? 'savedToGallery' : 'saveFailed');
  }

  /// Open a received PDF with an external viewer (after caching it
  /// so it also opens offline).
  Future<void> _openPdf(ChatMessage message) async {
    final url = message.mediaUrl;
    if (url == null) return;
    final file =
        await MediaService.ensureCached(url, message.id, ext: 'pdf');
    if (file == null) {
      if (!mounted) return;
      _showSnack('downloadFailed');
      return;
    }
    final uri = Uri.file(file.path);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (!mounted) return;
      _showSnack('downloadFailed');
    }
  }

  // ---------------------------------------------------------- message actions
  // Build 5 review pass: long-press a bubble for copy (text),
  // forward (any message) and delete (my own messages only).
  // Delete is the existing soft delete — the other side sees
  // "this message was deleted".

  void _showMessageActions(ChatMessage message) {
    final mine = message.senderId == _uid;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.reply),
              title: Text(tr(ctx, 'reply')),
              onTap: () {
                Navigator.of(ctx).pop();
                setState(() => _replyTo = message);
              },
            ),
            if (message.isText)
              ListTile(
                leading: const Icon(Icons.copy),
                title: Text(tr(ctx, 'copyMessage')),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await Clipboard.setData(
                      ClipboardData(text: message.body ?? ''));
                  if (!mounted) return;
                  _showSnack('messageCopied');
                },
              ),
            ListTile(
              leading: const Icon(Icons.forward),
              title: Text(tr(ctx, 'forwardMessage')),
              onTap: () {
                Navigator.of(ctx).pop();
                _forward(message);
              },
            ),
            if (mine)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: Text(
                  tr(ctx, 'deleteMessage'),
                  style: const TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _delete(message);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _forward(ChatMessage message) async {
    final target = await Navigator.of(context).push<ChatItem>(
      MaterialPageRoute(builder: (_) => const ForwardPickerScreen()),
    );
    if (target == null || !mounted) return;
    try {
      await ChatService.forwardMessage(target.id, message);
      if (!mounted) return;
      _showSnack('messageForwarded');
    } catch (_) {
      if (!mounted) return;
      _showSnack('sendFailed');
    }
  }

  Future<void> _delete(ChatMessage message) async {
    try {
      await ChatService.deleteMessage(message.id);
      if (!mounted) return;
      final updated = ChatMessage(
        id: message.id,
        chatId: message.chatId,
        senderId: message.senderId,
        kind: message.kind,
        body: message.body,
        mediaUrl: message.mediaUrl,
        mediaSizeBytes: message.mediaSizeBytes,
        durationSec: message.durationSec,
        createdAt: message.createdAt,
        editedAt: message.editedAt,
        deletedAt: DateTime.now().toUtc().toIso8601String(),
      );
      setState(() {
        final i = _messages.indexWhere((m) => m.id == message.id);
        if (i >= 0) _messages[i] = updated;
      });
      _showSnack('messageDeleted');
    } catch (_) {
      if (!mounted) return;
      _showSnack('sendFailed');
    }
  }

  // ---------------------------------------------------------- chat info
  // Build 5 review pass: tapping the chat title shows who you
  // are talking to — the other person's profile for a private
  // chat, the member list for a group.

  void _showChatInfo() {
    if (widget.chat.isGroup) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr(ctx, 'groupInfo')),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final m in _members)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundImage: m.profile?.avatarUrl != null
                          ? NetworkImage(m.profile!.avatarUrl!)
                          : null,
                      child: m.profile?.avatarUrl == null
                          ? Text(m.profile?.initial ?? '؟')
                          : null,
                    ),
                    title: Text(m.profile?.displayName ?? ''),
                    subtitle: Text(tr(
                        ctx, m.isAdmin ? 'admin' : 'member')),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(tr(ctx, 'cancel')),
            ),
          ],
        ),
      );
      return;
    }
    final p = widget.chat.otherProfile;
    if (p == null) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(ctx, 'chatInfo')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 44,
              backgroundImage: p.avatarUrl != null
                  ? NetworkImage(p.avatarUrl!)
                  : null,
              child: p.avatarUrl == null
                  ? Text(p.initial,
                      style: const TextStyle(fontSize: 32))
                  : null,
            ),
            const SizedBox(height: 12),
            Text(p.displayName,
                style: Theme.of(ctx).textTheme.titleLarge),
            if (p.phone != null) Text(p.phone!),
            if (p.department != null)
              Text('${p.faculty ?? ''} — ${p.department}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(tr(ctx, 'cancel')),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------- bubbles

  /// Has the other side read [message]? True when their
  /// last_read_message_id is this message or one after it.
  bool _isReadByOther(ChatMessage message) {
    final other = _members.where((m) => m.userId != _uid).toList();
    if (other.isEmpty) return false;
    final lastRead = other.first.lastReadMessageId;
    if (lastRead == null) return false;
    final idx = _messages.indexWhere((m) => m.id == lastRead);
    final myIdx = _messages.indexWhere((m) => m.id == message.id);
    return idx >= 0 && myIdx >= 0 && idx >= myIdx;
  }

  String _timeOf(ChatMessage message) {
    final dt = message.createdAt == null
        ? null
        : DateTime.tryParse(message.createdAt!)?.toLocal();
    if (dt == null) return '';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Widget _timeRow(ChatMessage message, Color fg) {
    final mine = message.senderId == _uid;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _timeOf(message),
          style: TextStyle(fontSize: 11, color: fg.withOpacity(0.7)),
        ),
        if (mine) ...[
          const SizedBox(width: 4),
          Icon(
            _isReadByOther(message) ? Icons.done_all : Icons.done,
            size: 14,
            color: _isReadByOther(message)
                ? Colors.lightBlueAccent
                : fg.withOpacity(0.7),
          ),
        ],
      ],
    );
  }

  Widget _bubble(ChatMessage message) {
    final mine = message.senderId == _uid;
    final ps = context.watchAppStateIsPashto();
    final bg = mine
        ? AppColors.outgoingBubble
        : (Theme.of(context).brightness == Brightness.dark
            ? AppColors.incomingBubbleDark
            : AppColors.incomingBubbleLight);
    final fg = mine
        ? Colors.white
        : Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black;
    return GestureDetector(
      onLongPress:
          message.isDeleted ? null : () => _showMessageActions(message),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (message.isDeleted)
                Text(
                  tr(context, 'deletedMessage'),
                  style: TextStyle(color: fg, fontStyle: FontStyle.italic),
                )
              else
                _mediaContent(message, fg),
              const SizedBox(height: 2),
              _timeRow(message, fg),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mediaContent(ChatMessage message, Color fg) {
    switch (message.kind) {
      case 'image':
        return _imageContent(message, fg);
      case 'video':
        return _videoContent(message, fg);
      case 'voice':
        return _VoiceBubble(message: message, fg: fg);
      case 'pdf':
        return _pdfContent(message, fg);
      default:
        return _textContent(message, fg);
    }
  }

  /// Text message — a reply («↩ name: original») renders its
  /// first line as a small quote card above the reply text.
  Widget _textContent(ChatMessage message, Color fg) {
    final body = message.body ?? '';
    if (!body.startsWith('↩ ')) {
      return Text(body, style: TextStyle(color: fg));
    }
    final nl = body.indexOf('\n');
    final quote = nl >= 0 ? body.substring(0, nl) : body;
    final rest = nl >= 0 ? body.substring(nl + 1) : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: fg.withOpacity(0.12),
            border: const Border(
              left: BorderSide(color: AppColors.amber, width: 3),
            ),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            quote,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(rest, style: TextStyle(color: fg)),
      ],
    );
  }

  Widget _imageContent(ChatMessage message, Color fg) {
    final url = message.mediaUrl ?? '';
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 240),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ImageViewerScreen(message: message),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: CachedNetworkImage(
                    imageUrl: url,
                    width: 240,
                    height: 180,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => const SizedBox(
                      width: 240,
                      height: 180,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    errorWidget: (context, url, error) => const SizedBox(
                      width: 240,
                      height: 180,
                      child: Icon(Icons.broken_image, size: 48),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 4,
                bottom: 4,
                child: _saveButton(() => _quickSave(message)),
              ),
            ],
          ),
          if ((message.body ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(message.body!, style: TextStyle(color: fg)),
          ],
        ],
      ),
    );
  }

  Widget _videoContent(ChatMessage message, Color fg) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 240),
      child: Stack(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VideoPlayerScreen(message: message),
              ),
            ),
            child: Container(
              width: 240,
              height: 140,
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.play_circle_filled,
                      size: 52, color: Colors.white),
                  const SizedBox(height: 4),
                  Text(
                    tr(context, 'videoMessage'),
                    style: const TextStyle(color: Colors.white),
                  ),
                  if (message.durationSec != null)
                    Text(
                      MediaService.formatDuration(message.durationSec!),
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12),
                    ),
                  if (message.mediaSizeBytes > 0)
                    Text(
                      MediaService.formatSize(message.mediaSizeBytes),
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 4,
            bottom: 4,
            child: _saveButton(() => _quickSave(message)),
          ),
        ],
      ),
    );
  }

  Widget _pdfContent(ChatMessage message, Color fg) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: InkWell(
        onTap: () => _openPdf(message),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.picture_as_pdf, color: fg, size: 36),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message.body ?? tr(context, 'pdfMessage'),
                    style: TextStyle(color: fg),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (message.mediaSizeBytes > 0)
                    Text(
                      MediaService.formatSize(message.mediaSizeBytes),
                      style: TextStyle(color: fg.withOpacity(0.7), fontSize: 12),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Small round download button overlaid on photo/video bubbles.
  Widget _saveButton(VoidCallback onPressed) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.black54,
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: const Icon(Icons.download, color: Colors.white, size: 20),
        tooltip: tr(context, 'saveToGallery'),
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      ),
    );
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _typingTimer?.cancel();
    _recorder.dispose();
    _channel?.unsubscribe();
    _typingChannel?.unsubscribe();
    _input.dispose();
    _scroll.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Messages to show: all of them, or only the ones matching
  /// the in-chat search query (Build 5, my choice).
  List<ChatMessage> get _visibleMessages {
    if (!_searching || _searchQuery.trim().isEmpty) return _messages;
    final q = _searchQuery.trim().toLowerCase();
    return _messages
        .where((m) => (m.body ?? '').toLowerCase().contains(q))
        .toList();
  }

  /// Date chip label for a message day (Today / Yesterday /
  /// d/m/yyyy). Used for the date separators (Build 5, my choice).
  String _dateLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return tr(context, 'today');
    if (diff == 1) return tr(context, 'yesterday');
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  Widget _dateChip(String label) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleMessages;
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: tr(context, 'searchMessages'),
                  hintStyle: const TextStyle(color: Colors.white70),
                  border: InputBorder.none,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              )
            : GestureDetector(
                onTap: _showChatInfo,
                child: Column(
                  children: [
                    Text(_title),
                    if (_typingName != null)
                      Text(
                        '$_typingName ${tr(context, 'typing')}',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.white70),
                      )
                    else if (widget.chat.isGroup)
                      Text(
                        '${_members.length} ${tr(context, 'members')}',
                        style: const TextStyle(fontSize: 12),
                      ),
                  ],
                ),
              ),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search),
            tooltip: tr(context, 'searchMessages'),
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) {
                _searchQuery = '';
                _searchController.clear();
              }
            }),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : _messages.isEmpty
                        ? Center(child: Text(tr(context, 'noMessages')))
                        : visible.isEmpty
                            ? Center(
                                child: Text(tr(context, 'noResults')))
                            : ListView.builder(
                                controller: _scroll,
                                itemCount: visible.length,
                                itemBuilder: (context, i) {
                                  final message = visible[i];
                                  final dt = DateTime.tryParse(
                                          message.createdAt ?? '')
                                      ?.toLocal();
                                  var showDate = false;
                                  if (dt != null) {
                                    if (i == 0) {
                                      showDate = true;
                                    } else {
                                      final prev = DateTime.tryParse(
                                              visible[i - 1].createdAt ??
                                                  '')
                                          ?.toLocal();
                                      showDate = prev == null ||
                                          prev.year != dt.year ||
                                          prev.month != dt.month ||
                                          prev.day != dt.day;
                                    }
                                  }
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (showDate)
                                        _dateChip(_dateLabel(dt!)),
                                      _bubble(message),
                                    ],
                                  );
                                },
                              ),
          ),
          if (_sendingMedia) const LinearProgressIndicator(),
          // Reply preview bar (Build 5, my choice): shows what
          // the reply answers, with × to cancel the reply.
          if (_replyTo != null)
            Container(
              color: Theme.of(context).cardColor,
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.reply,
                      size: 18, color: AppColors.teal),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _replyTo!.isText
                          ? (_replyTo!.body ?? '')
                          : _replyTo!.preview(
                              context.watchAppStateIsPashto()),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                        minWidth: 28, minHeight: 28),
                    onPressed: () => setState(() => _replyTo = null),
                  ),
                ],
              ),
            ),
          if (_isRecording)
            Container(
              color: Colors.red.shade50,
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.fiber_manual_record,
                      color: Colors.red, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    '${tr(context, 'recording')} ${MediaService.formatDuration(_recordSeconds)}',
                    style: const TextStyle(color: Colors.red),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _cancelRecording,
                    child: Text(tr(context, 'cancelRecording')),
                  ),
                  FilledButton(
                    onPressed: _stopRecordingAndSend,
                    child: Text(tr(context, 'stopAndSend')),
                  ),
                ],
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.attach_file),
                    tooltip: tr(context, 'pdfMessage'),
                    onPressed: _sendingMedia ? null : _showAttachSheet,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      decoration: InputDecoration(
                        hintText: tr(context, 'typeMessage'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      onChanged: (_) => _sendTyping(),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _isRecording ? Icons.stop_circle : Icons.mic,
                      color: _isRecording ? Colors.red : null,
                    ),
                    tooltip: tr(context, 'voiceMessage'),
                    onPressed: _sendingMedia
                        ? null
                        : (_isRecording
                            ? _stopRecordingAndSend
                            : _startRecording),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send),
                    tooltip: tr(context, 'send'),
                    onPressed: _send,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Voice message bubble — play / pause with a progress bar.
/// Plays from the cached file when it exists (offline), otherwise
/// downloads it first, then plays from the file.
class _VoiceBubble extends StatefulWidget {
  const _VoiceBubble({required this.message, required this.fg});

  final ChatMessage message;
  final Color fg;

  @override
  State<_VoiceBubble> createState() => _VoiceBubbleState();
}

class _VoiceBubbleState extends State<_VoiceBubble> {
  final AudioPlayer _player = AudioPlayer();
  PlayerState _state = PlayerState.stopped;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((s) {
      if (!mounted) return;
      setState(() => _state = s);
    });
    _player.onDurationChanged.listen((d) {
      if (!mounted) return;
      setState(() => _duration = d);
    });
    _player.onPositionChanged.listen((p) {
      if (!mounted) return;
      setState(() => _position = p);
    });
    _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _state = PlayerState.stopped;
        _position = Duration.zero;
      });
    });
  }

  Future<void> _toggle() async {
    if (_state == PlayerState.playing) {
      await _player.pause();
      return;
    }
    if (_state == PlayerState.paused) {
      await _player.resume();
      return;
    }
    final url = widget.message.mediaUrl;
    if (url == null) return;
    setState(() => _loading = true);
    final file = await MediaService.ensureCached(url, widget.message.id);
    if (!mounted) return;
    setState(() => _loading = false);
    try {
      if (file != null) {
        await _player.play(DeviceFileSource(file.path));
      } else {
        await _player.play(UrlSource(url));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'downloadFailed'))),
      );
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = _duration.inMilliseconds > 0
        ? _duration.inMilliseconds.toDouble()
        : ((widget.message.durationSec ?? 0) * 1000).toDouble();
    // num.clamp returns num — force double, or the Slider's
    // double parameters reject the value (CI build 3 failure).
    final double pos =
        _position.inMilliseconds.toDouble().clamp(0, total).toDouble();
    final label = _duration.inMilliseconds > 0
        ? MediaService.formatDuration(_duration.inSeconds)
        : MediaService.formatDuration(widget.message.durationSec ?? 0);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 240, minWidth: 180),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _loading
              ? const SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : IconButton(
                  icon: Icon(
                    _state == PlayerState.playing
                        ? Icons.pause_circle_filled
                        : Icons.play_circle_filled,
                    size: 36,
                  ),
                  color: widget.fg,
                  onPressed: _toggle,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 36, minHeight: 36),
                ),
          Expanded(
            child: Slider(
              value: total > 0 ? pos : 0.0,
              max: total > 0 ? total : 1.0,
              onChanged: (v) => _player.seek(
                Duration(milliseconds: v.toInt()),
              ),
            ),
          ),
          Text(label, style: TextStyle(color: widget.fg, fontSize: 12)),
        ],
      ),
    );
  }
}
