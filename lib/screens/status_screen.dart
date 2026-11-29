// Status — WhatsApp-like Status tab (Build 5).
// A status is a text or a photo, visible to all users for 24
// hours after posting (expires_at in the statuses table; the
// query only returns unexpired rows). Photos go to the
// 'chat-media' bucket, like photo messages.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/chat_service.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/chat_cards.dart';

class StatusScreen extends StatefulWidget {
  const StatusScreen({super.key});

  @override
  State<StatusScreen> createState() => _StatusScreenState();
}

class _StatusScreenState extends State<StatusScreen> {
  List<StatusItem> _items = [];
  bool _loading = true;
  bool _notReady = false;

  String get _uid => context.read<AppState>().userId ?? '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _notReady = false;
    });
    try {
      final items = await ChatService.fetchStatuses();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      // Most likely the statuses table is not created yet
      // (status-migration.sql not run): say so plainly.
      if (!mounted) return;
      setState(() {
        _loading = false;
        _notReady = true;
      });
    }
  }

  List<StatusItem> get _mine =>
      _items.where((s) => s.userId == _uid).toList();

  /// Other users' statuses, grouped by user (newest poster
  /// first, statuses newest first inside each group).
  List<List<StatusItem>> get _grouped {
    final groups = <String, List<StatusItem>>{};
    final order = <String>[];
    for (final s in _items) {
      if (s.userId == _uid) continue;
      if (!groups.containsKey(s.userId)) {
        groups[s.userId] = [];
        order.add(s.userId);
      }
      groups[s.userId]!.add(s);
    }
    return order.map((id) => groups[id]!).toList();
  }

  String _timeOf(StatusItem s) {
    final dt = DateTime.tryParse(s.createdAt ?? '')?.toLocal();
    if (dt == null) return '';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _addTextStatus() async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(ctx, 'textStatus')),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 4,
          decoration: InputDecoration(hintText: tr(ctx, 'statusHint')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(tr(ctx, 'cancelRecording')),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(ctx).pop(controller.text.trim()),
            child: Text(tr(ctx, 'send')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (text == null || text.isEmpty || !mounted) return;
    try {
      await ChatService.postTextStatus(text);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'statusPosted'))),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'sendFailed'))),
      );
    }
  }

  Future<void> _addPhotoStatus() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 80,
    );
    if (picked == null || !mounted) return;
    try {
      await ChatService.postImageStatus(File(picked.path));
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'statusPosted'))),
      );
    } on MediaTooLargeError {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'tooLargePhoto'))),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'sendFailed'))),
      );
    }
  }

  void _showAddSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.text_fields),
              title: Text(tr(ctx, 'textStatus')),
              onTap: () {
                Navigator.of(ctx).pop();
                _addTextStatus();
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo),
              title: Text(tr(ctx, 'photoStatus')),
              onTap: () {
                Navigator.of(ctx).pop();
                _addPhotoStatus();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteMine(StatusItem s) async {
    try {
      await ChatService.deleteStatus(s.id);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'statusDeleted'))),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'sendFailed'))),
      );
    }
  }

  Future<void> _openViewer(List<StatusItem> group) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => StatusViewerScreen(items: group)),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_notReady) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            tr(context, 'statusNotReady'),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final mine = _mine;
    final groups = _grouped;
    final myProfile = context.watch<AppState>().profile;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        children: [
          Card(
            margin:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: _showAddSheet,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        RingAvatar(
                          imageUrl: myProfile?.avatarUrl,
                          fallback: myProfile?.initial,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            decoration: const BoxDecoration(
                              color: AppColors.teal,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.add,
                                size: 16, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr(context, 'myStatus'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            mine.isEmpty
                                ? tr(context, 'addStatus')
                                : '${mine.length} • ${_timeOf(mine.first)}',
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (mine.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: tr(context, 'deleteStatus'),
                        onPressed: () => _deleteMine(mine.first),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (groups.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                tr(context, 'noStatuses'),
                textAlign: TextAlign.center,
              ),
            ),
          for (final group in groups)
            ContactCard(
              title: group.first.profile?.displayName ?? '',
              subtitle: '${group.length} • ${_timeOf(group.first)}',
              avatarUrl: group.first.profile?.avatarUrl,
              fallback: group.first.profile?.initial,
              onTap: () => _openViewer(group),
            ),
        ],
      ),
    );
  }
}

/// Full-screen status viewer — tap anywhere to close.
class StatusViewerScreen extends StatefulWidget {
  const StatusViewerScreen({super.key, required this.items});

  final List<StatusItem> items;

  @override
  State<StatusViewerScreen> createState() => _StatusViewerScreenState();
}

class _StatusViewerScreenState extends State<StatusViewerScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final item = widget.items[_index];
    final name = item.profile?.displayName ?? '';
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundImage: item.profile?.avatarUrl != null
                  ? NetworkImage(item.profile!.avatarUrl!)
                  : null,
              child: item.profile?.avatarUrl == null
                  ? Text(item.profile?.initial ?? '؟')
                  : null,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(name)),
          ],
        ),
      ),
      body: GestureDetector(
        onTap: () {
          if (_index + 1 < widget.items.length) {
            setState(() => _index++);
          } else {
            Navigator.of(context).pop();
          }
        },
        child: Center(
          child: item.isImage && item.mediaUrl != null
              ? Image.network(item.mediaUrl!, fit: BoxFit.contain)
              : Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    item.body ?? '',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
        ),
      ),
      bottomNavigationBar: widget.items.length > 1
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < widget.items.length; i++)
                      Container(
                        width: 32,
                        height: 4,
                        margin:
                            const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: i == _index
                              ? Colors.white
                              : Colors.white30,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
