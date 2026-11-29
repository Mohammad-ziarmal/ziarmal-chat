// Chats list — the home screen after login.
// WhatsApp-like tabs (Build 5): «چیټونه» and «وضعیت»
// (Status, 24h). The creator's photo is the avatar in the
// app bar — tapping it opens Settings. Pull down to refresh.
// Tapping a chat opens it; the + button starts a new private
// chat or creates a group (open to everyone, Build 5).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/chat_service.dart';
import '../services/store.dart';
import '../widgets/chat_cards.dart';
import 'chat_screen.dart';
import 'new_chat_screen.dart';
import 'profile_screen.dart';
import 'status_screen.dart';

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
      // Pinned chats sort to the top (Build 5, my choice);
      // inside each group, newest activity first.
      final state = context.read<AppState>();
      chats.sort((a, b) {
        final pa = state.isPinned(a.id) ? 0 : 1;
        final pb = state.isPinned(b.id) ? 0 : 1;
        if (pa != pb) return pa.compareTo(pb);
        return (b.lastMessageAt ?? b.createdAt ?? '')
            .compareTo(a.lastMessageAt ?? a.createdAt ?? '');
      });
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

  // Build 5 review pass: long-press a chat for mute/unmute and
  // delete (leave) the chat. Muting is stored on this phone
  // only; deleting removes my membership — the chat stays for
  // the other members.
  void _showChatActions(ChatItem chat) {
    final state = context.read<AppState>();
    final muted = state.isMuted(chat.id);
    final pinned = state.isPinned(chat.id);
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(pinned ? Icons.push_pin : Icons.push_pin_outlined),
              title: Text(tr(
                  ctx, pinned ? 'unpinChat' : 'pinChat')),
              onTap: () {
                Navigator.of(ctx).pop();
                state.togglePin(chat.id);
                _load();
              },
            ),
            ListTile(
              leading: Icon(muted ? Icons.volume_up : Icons.volume_off),
              title: Text(tr(
                  ctx, muted ? 'unmuteChat' : 'muteChat')),
              onTap: () {
                Navigator.of(ctx).pop();
                state.toggleMute(chat.id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: Text(
                tr(ctx, 'deleteChat'),
                style: const TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _confirmDeleteChat(chat);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteChat(ChatItem chat) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(ctx, 'deleteChat')),
        content: Text(tr(ctx, 'deleteChatConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr(ctx, 'cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(tr(ctx, 'deleteChat')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ChatService.leaveChat(chat.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'chatDeleted'))),
      );
      _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'sendFailed'))),
      );
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          // The creator's photo — visible on the main screen
          // (Build 5). Tapping it opens Settings.
          leading: Padding(
            padding: const EdgeInsets.all(8),
            child: GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              ),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Color(0xFFF9A825),
                  shape: BoxShape.circle,
                ),
                child: const CircleAvatar(
                  backgroundImage:
                      AssetImage('assets/images/creator-photo.jpg'),
                ),
              ),
            ),
          ),
          title: Text(tr(context, 'appTitle')),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings),
              tooltip: tr(context, 'settings'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              ),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: tr(context, 'chats')),
              Tab(text: tr(context, 'status')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _chatsTab(context),
            const StatusScreen(),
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
      ),
    );
  }

  Widget _chatsTab(BuildContext context) {
    return Column(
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
                              final state = context.watch<AppState>();
                              return ChatListCard(
                                title: _titleOf(chat),
                                preview: last?.preview(context
                                    .watchAppStateIsPashto()),
                                time: _timeOf(chat),
                                unreadCount: chat.unreadCount,
                                isGroup: chat.isGroup,
                                avatarUrl: chat.isGroup
                                    ? null
                                    : chat.otherProfile?.avatarUrl,
                                fallback: chat.otherProfile?.initial,
                                muted: state.isMuted(chat.id),
                                pinned: state.isPinned(chat.id),
                                onTap: () => _open(chat),
                                onLongPress: () =>
                                    _showChatActions(chat),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}
