// One chat — message list + text send, live via Realtime.
// Phase 1/2: text messages only. The attach (+) and mic buttons
// show the Phase 3 note; they do not pretend to work.
// Read ticks: a message I sent shows ✓✓ when the other member's
// last_read_message_id has reached it (Phase 2).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/chat_service.dart';
import '../services/store.dart';
import '../theme.dart';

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

  String get _uid => context.read<AppState>().userId ?? '';

  String get _title {
    if (widget.chat.isGroup) return widget.chat.title ?? '';
    return widget.chat.otherProfile?.displayName ?? '';
  }

  @override
  void initState() {
    super.initState();
    _load();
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
    try {
      final sent = await ChatService.sendText(widget.chat.id, text);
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
    return Align(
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
          children: [
            Text(
              message.isDeleted
                  ? tr(context, 'deletedMessage')
                  : message.isText
                      ? (message.body ?? '')
                      : message.preview(ps),
              style: TextStyle(
                color: fg,
                fontStyle:
                    message.isDeleted ? FontStyle.italic : FontStyle.normal,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _timeOf(message),
                  style: TextStyle(
                    fontSize: 11,
                    color: fg.withOpacity(0.7),
                  ),
                ),
                if (mine) ...[
                  const SizedBox(width: 4),
                  Icon(
                    _isReadByOther(message)
                        ? Icons.done_all
                        : Icons.done,
                    size: 14,
                    color: _isReadByOther(message)
                        ? Colors.lightBlueAccent
                        : fg.withOpacity(0.7),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _mediaSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr(context, 'mediaComingSoon'))),
    );
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(_title),
            if (widget.chat.isGroup)
              Text(
                '${_members.length} ${tr(context, 'members')}',
                style: const TextStyle(fontSize: 12),
              ),
          ],
        ),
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
                        : ListView.builder(
                            controller: _scroll,
                            itemCount: _messages.length,
                            itemBuilder: (context, i) =>
                                _bubble(_messages[i]),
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
                    onPressed: _mediaSoon,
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
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.mic),
                    tooltip: tr(context, 'voiceMessage'),
                    onPressed: _mediaSoon,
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
