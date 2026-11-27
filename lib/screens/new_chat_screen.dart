// Start a new chat — pick a student to message 1-to-1.
// Department groups are listed below, but creating them is
// Phase 4: tapping one shows the honest "coming in Phase 4" note
// instead of pretending it works.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/university.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/chat_service.dart';
import '../services/store.dart';
import 'chat_screen.dart';

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({super.key});

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  List<Profile> _profiles = [];
  List<Profile> _filtered = [];
  bool _loading = true;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(_applyFilter);
  }

  Future<void> _load() async {
    try {
      final uid = context.read<AppState>().userId;
      final all = await ChatService.fetchAllProfiles();
      if (!mounted) return;
      setState(() {
        _profiles = all.where((p) => p.id != uid).toList();
        _loading = false;
      });
      _applyFilter();
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _applyFilter() {
    final q = _search.text.trim();
    setState(() {
      _filtered = q.isEmpty
          ? _profiles
          : _profiles
              .where((p) =>
                  p.displayName.contains(q) ||
                  (p.department ?? '').contains(q))
              .toList();
    });
  }

  Future<void> _startChat(Profile other) async {
    final chatId = await ChatService.getOrCreatePrivateChat(other.id);
    if (!mounted) return;
    final chat = ChatItem(
      id: chatId,
      type: 'private',
      otherProfile: other,
    );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => ChatScreen(chat: chat)),
    );
  }

  void _groupSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr(context, 'groupComingSoon'))),
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ps = context.watchAppStateIsPashto();
    final faculties =
        ps ? University.facultiesPs : University.facultiesEn;
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'newChat'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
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
                for (final p in _filtered)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundImage: p.avatarUrl != null
                          ? NetworkImage(p.avatarUrl!)
                          : null,
                      child: p.avatarUrl == null
                          ? Text(p.initial)
                          : null,
                    ),
                    title: Text(p.displayName),
                    subtitle: p.department == null
                        ? null
                        : Text(p.department!),
                    onTap: () => _startChat(p),
                  ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    tr(context, 'newGroup'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (final f in faculties)
                  ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.group)),
                    title: Text(f),
                    subtitle: Text(ps
                        ? 'د څانګې ګروپ'
                        : 'Department group'),
                    onTap: _groupSoon,
                  ),
              ],
            ),
    );
  }
}
