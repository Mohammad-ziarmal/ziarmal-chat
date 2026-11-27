// Chats list — the home screen after login.
// Loads the user's chats from Supabase, newest activity first.
// Pull down to refresh. Tapping a chat opens it; the + button
// starts a new private chat (groups arrive in Phase 4).

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/chat_service.dart';
import 'chat_screen.dart';
import 'new_chat_screen.dart';
import 'profile_screen.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  List<ChatItem> _chats = [];
  List<ChatItem> _filtered = [];
  bool _loading = true;
  String? _error;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(_applyFilter);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final chats = await ChatService.fetchMyChats();
      if (!mounted) return;
      setState(() {
        _chats = chats;
        _loading = false;
      });
      _applyFilter();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = tr(context, 'sendFailed');
      });
    }
  }

  void _applyFilter() {
    final q = _search.text.trim();
    setState(() {
      _filtered = q.isEmpty
          ? _chats
          : _chats.where((c) => _titleOf(c).contains(q)).toList();
    });
  }

  String _titleOf(ChatItem chat) {
    if (chat.isGroup) return chat.title ?? '';
    return chat.otherProfile?.displayName ?? '';
  }

  String _timeOf(ChatItem chat) {
    final raw = chat.lastMessageAt ?? chat.createdAt;
    if (raw == null) return '';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return '';
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  Future<void> _open(ChatItem chat) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatScreen(chat: chat)),
    );
    // A message may have arrived while the chat was open.
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'appTitle')),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            tooltip: tr(context, 'profile'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: tr(context, 'searchHint'),
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : _filtered.isEmpty
                        ? Center(child: Text(tr(context, 'noChats')))
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.builder(
                              itemCount: _filtered.length,
                              itemBuilder: (context, i) {
                                final chat = _filtered[i];
                                final last = chat.lastMessage;
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundImage:
                                        chat.otherProfile?.avatarUrl != null
                                            ? NetworkImage(chat.otherProfile!
                                                .avatarUrl!)
                                            : null,
                                    child: chat.otherProfile?.avatarUrl == null
                                        ? Text(chat.isGroup
                                            ? '◉'
                                            : (chat.otherProfile?.initial ??
                                                '؟'))
                                        : null,
                                  ),
                                  title: Text(_titleOf(chat)),
                                  subtitle: last == null
                                      ? null
                                      : Text(
                                          last.preview(context
                                              .watchAppStateIsPashto()),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                  trailing: Text(_timeOf(chat)),
                                  onTap: () => _open(chat),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: tr(context, 'newChat'),
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NewChatScreen()),
          );
          _load();
        },
        child: const Icon(Icons.chat),
      ),
    );
  }
}
