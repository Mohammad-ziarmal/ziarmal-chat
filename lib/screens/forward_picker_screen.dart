// Forward picker (Build 5 review pass) — pick one of my
// chats to forward a message to. Returns the chosen ChatItem
// to the caller (or null when cancelled).

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/chat_service.dart';
import '../widgets/chat_cards.dart';

class ForwardPickerScreen extends StatefulWidget {
  const ForwardPickerScreen({super.key});

  @override
  State<ForwardPickerScreen> createState() => _ForwardPickerScreenState();
}

class _ForwardPickerScreenState extends State<ForwardPickerScreen> {
  List<ChatItem> _chats = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final chats = await ChatService.fetchMyChats();
      if (!mounted) return;
      setState(() {
        _chats = chats;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _titleOf(ChatItem chat) {
    if (chat.isGroup) return chat.title ?? '';
    return chat.otherProfile?.displayName ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'forwardTo'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _chats.isEmpty
              ? Center(child: Text(tr(context, 'noChats')))
              : ListView.builder(
                  itemCount: _chats.length,
                  itemBuilder: (context, i) {
                    final chat = _chats[i];
                    return ChatListCard(
                      title: _titleOf(chat),
                      isGroup: chat.isGroup,
                      avatarUrl: chat.isGroup
                          ? null
                          : chat.otherProfile?.avatarUrl,
                      fallback: chat.otherProfile?.initial,
                      onTap: () => Navigator.of(context).pop(chat),
                    );
                  },
                ),
    );
  }
}
