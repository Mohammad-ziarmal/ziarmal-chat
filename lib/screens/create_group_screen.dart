// Create a group — open to EVERYONE (Build 5), not only
// students and not only department groups.
// Any user picks any group name and any members and becomes the
// group's admin. Department groups stay as preset suggestions
// on the New Chat screen: tapping one opens this screen with
// the department name already filled in.
// Groups use the existing chats / chat_members tables
// (ChatService.createGroupChat); no schema change was needed.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/chat_service.dart';
import '../services/store.dart';
import 'chat_screen.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key, this.initialTitle});

  /// Prefilled group name (e.g. a department name tapped on
  /// the New Chat screen). Null for a blank new group.
  final String? initialTitle;

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _name = TextEditingController();
  List<Profile> _profiles = [];
  final _selected = <String>{};
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name.text = widget.initialTitle ?? '';
    _load();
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
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    final title = _name.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'fillGroupName'))),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final chatId = await ChatService.createGroupChat(
        title,
        _selected.toList(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'groupCreated'))),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            chat: ChatItem(id: chatId, type: 'group', title: title),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'sendFailed'))),
      );
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'createGroup'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: _name,
                    decoration: InputDecoration(
                      labelText: tr(context, 'groupName'),
                      hintText: tr(context, 'groupNameHint'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      tr(context, 'addMembers'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final p in _profiles)
                        CheckboxListTile(
                          value: _selected.contains(p.id),
                          onChanged: (v) => setState(() {
                            if (v == true) {
                              _selected.add(p.id);
                            } else {
                              _selected.remove(p.id);
                            }
                          }),
                          secondary: CircleAvatar(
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
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _create,
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2),
                            )
                          : Text(tr(context, 'createGroup')),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
