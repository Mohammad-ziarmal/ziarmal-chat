// Start a new chat — pick anyone to message 1-to-1.
// Groups are open to EVERYONE (Build 5): any user can create
// a group with any name and any members. Department groups are
// listed below as preset suggestions — tapping one opens the
// group creator with that department name already filled in.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/university.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/chat_service.dart';
import '../services/store.dart';
import 'chat_screen.dart';
import 'create_group_screen.dart';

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

  Future<void> _createGroup([String? initialTitle]) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateGroupScreen(initialTitle: initialTitle),
      ),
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
                  child: FilledButton.icon(
                    onPressed: () => _createGroup(),
                    icon: const Icon(Icons.group_add),
                    label: Text(tr(context, 'createGroup')),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    tr(context, 'suggestedGroups'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (final f in faculties)
                  ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.group)),
                    title: Text(f),
                    subtitle: Text(tr(context, 'departmentGroup')),
                    onTap: () => _createGroup(f),
                  ),
              ],
            ),
    );
  }
}
