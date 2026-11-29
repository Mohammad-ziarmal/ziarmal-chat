// ChatService — all Supabase calls for Ziarmal Chat.
// Mirrors the library Admin App's SupabaseService patterns:
// _requireConfigured, .from(...).select/insert/update/delete,
// .select('id') after insert. No secret is ever in this file.
//
// Phase 1 implements: profiles, my chats, messages (read + text
// send), private-chat creation, Realtime subscription per open
// chat, and read ticks. Phase 3 adds media upload (sendMedia
// below). Groups are Phase 4.

import 'dart:io';

import 'package:mime/mime.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';

class NotConfiguredError implements Exception {
  const NotConfiguredError();
  @override
  String toString() => 'Supabase is not configured.';
}

class ChatService {
  static bool get isConfigured {
    try {
      Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  static SupabaseClient get _client {
    if (!isConfigured) throw const NotConfiguredError();
    return Supabase.instance.client;
  }

  static void _requireConfigured() {
    if (!isConfigured) throw const NotConfiguredError();
  }

  // ---------------------------------------------------------- profiles

  static Future<Profile?> fetchProfile(String userId) async {
    _requireConfigured();
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return null;
    return Profile.fromMap(row as Map<String, dynamic>);
  }

  /// All profiles, for starting a new chat (Phase 2 search).
  /// Ordered by name; the list is small at Helmand scale.
  static Future<List<Profile>> fetchAllProfiles() async {
    _requireConfigured();
    final rows = await _client
        .from('profiles')
        .select()
        .order('display_name');
    return (rows as List)
        .map((e) => Profile.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  /// Create or replace the signed-in user's profile row.
  static Future<void> upsertProfile(Profile profile) async {
    _requireConfigured();
    await _client.from('profiles').upsert(profile.toMap());
  }

  // ---------------------------------------------------------- chats

  /// Chats the signed-in user belongs to, newest activity first.
  /// For private chats the other member's profile is attached so
  /// the list can show their name and avatar.
  static Future<List<ChatItem>> fetchMyChats() async {
    _requireConfigured();
    final uid = _client.auth.currentUser!.id;

    final memberRows = await _client
        .from('chat_members')
        .select('chat_id')
        .eq('user_id', uid);
    final chatIds = (memberRows as List)
        .map((e) => (e as Map<String, dynamic>)['chat_id'] as String)
        .toList();
    if (chatIds.isEmpty) return <ChatItem>[];

    final chatRows = await _client
        .from('chats')
        .select()
        .inFilter('id', chatIds)
        .order('created_at', ascending: false);
    final chats = (chatRows as List)
        .map((e) => ChatItem.fromMap(e as Map<String, dynamic>))
        .toList();

    // Last message per chat (one query per chat is too slow at
    // scale, but fine for Phase 2; Phase 5 moves this to a view).
    final out = <ChatItem>[];
    for (final chat in chats) {
      final lastRows = await _client
          .from('messages')
          .select()
          .eq('chat_id', chat.id)
          .order('created_at', ascending: false)
          .limit(1);
      ChatMessage? last;
      if ((lastRows as List).isNotEmpty) {
        last = ChatMessage.fromMap(lastRows.first as Map<String, dynamic>);
      }
      Profile? other;
      if (!chat.isGroup) {
        final others = await _client
            .from('chat_members')
            .select('user_id')
            .eq('chat_id', chat.id)
            .neq('user_id', uid)
            .limit(1);
        if ((others as List).isNotEmpty) {
          final otherId =
              (others.first as Map<String, dynamic>)['user_id'] as String;
          other = await fetchProfile(otherId);
        }
      }
      // Unread count (Build 5 badge): messages from others
      // newer than my last read message. If I never opened the
      // chat, every message from others counts.
      int unread = 0;
      try {
        final memberRow = await _client
            .from('chat_members')
            .select('last_read_message_id')
            .eq('chat_id', chat.id)
            .eq('user_id', uid)
            .maybeSingle();
        final lastReadId =
            (memberRow as Map<String, dynamic>?)?['last_read_message_id']
                as String?;
        String? readAt;
        if (lastReadId != null) {
          final readRow = await _client
              .from('messages')
              .select('created_at')
              .eq('id', lastReadId)
              .maybeSingle();
          readAt = (readRow as Map<String, dynamic>?)?['created_at']
              as String?;
        }
        var query = _client
            .from('messages')
            .select('id')
            .eq('chat_id', chat.id)
            .neq('sender_id', uid);
        if (readAt != null) {
          query = query.gt('created_at', readAt);
        }
        final unreadRows = await query;
        unread = (unreadRows as List).length;
      } catch (_) {
        unread = 0;
      }
      out.add(chat.copyWith(
        lastMessage: last,
        lastMessageAt: last?.createdAt,
        otherProfile: other,
        unreadCount: unread,
      ));
    }
    // Newest activity first (a chat with no messages sorts by its
    // own creation time).
    out.sort((a, b) => (b.lastMessageAt ?? b.createdAt ?? '')
        .compareTo(a.lastMessageAt ?? a.createdAt ?? ''));
    return out;
  }

  /// Find the existing private chat with [otherUserId], or create
  /// one (chat row + both memberships). Returns the chat id.
  static Future<String> getOrCreatePrivateChat(String otherUserId) async {
    _requireConfigured();
    final uid = _client.auth.currentUser!.id;

    // Look for a private chat whose members are exactly us two.
    final myRows = await _client
        .from('chat_members')
        .select('chat_id')
        .eq('user_id', uid);
    final myChatIds = (myRows as List)
        .map((e) => (e as Map<String, dynamic>)['chat_id'] as String)
        .toList();
    if (myChatIds.isNotEmpty) {
      final shared = await _client
          .from('chat_members')
          .select('chat_id')
          .eq('user_id', otherUserId)
          .inFilter('chat_id', myChatIds);
      for (final row in (shared as List)) {
        final chatId = (row as Map<String, dynamic>)['chat_id'] as String;
        final chat = await _client
            .from('chats')
            .select('type')
            .eq('id', chatId)
            .maybeSingle();
        if (chat != null && (chat as Map)['type'] == 'private') {
          return chatId;
        }
      }
    }

    final inserted = await _client
        .from('chats')
        .insert({'type': 'private', 'created_by': uid}).select('id');
    final chatId = (inserted as List).first['id'] as String;
    await _client.from('chat_members').insert([
      {'chat_id': chatId, 'user_id': uid, 'role': 'admin'},
      {'chat_id': chatId, 'user_id': otherUserId, 'role': 'member'},
    ]);
    return chatId;
  }

  /// Create a group chat (Phase 4). The creator becomes admin.
  static Future<String> createGroupChat(
    String title,
    List<String> memberUserIds,
  ) async {
    _requireConfigured();
    final uid = _client.auth.currentUser!.id;
    final inserted = await _client.from('chats').insert(
        {'type': 'group', 'title': title, 'created_by': uid}).select('id');
    final chatId = (inserted as List).first['id'] as String;
    final members = <Map<String, dynamic>>[
      {'chat_id': chatId, 'user_id': uid, 'role': 'admin'},
      for (final m in memberUserIds)
        if (m != uid) {'chat_id': chatId, 'user_id': m, 'role': 'member'},
    ];
    await _client.from('chat_members').insert(members);
    return chatId;
  }

  static Future<List<ChatMember>> fetchMembers(String chatId) async {
    _requireConfigured();
    final rows = await _client
        .from('chat_members')
        .select()
        .eq('chat_id', chatId)
        .order('joined_at');
    final members = (rows as List)
        .map((e) => ChatMember.fromMap(e as Map<String, dynamic>))
        .toList();
    final out = <ChatMember>[];
    for (final m in members) {
      final profile = await fetchProfile(m.userId);
      out.add(ChatMember(
        chatId: m.chatId,
        userId: m.userId,
        role: m.role,
        lastReadMessageId: m.lastReadMessageId,
        profile: profile,
      ));
    }
    return out;
  }

  // ---------------------------------------------------------- status
  // Build 5 — WhatsApp-like Status, 24-hour expiry.
  // Photos reuse the 'chat-media' bucket under
  // <my-user-id>/status-<millis>.jpg (≤ 5 MB, same cap as a
  // photo message). The statuses table is created by
  // hidden_files/status-migration.sql; until it is run, the
  // queries below throw and the UI shows the 'statusNotReady'
  // note instead of crashing.

  /// All unexpired statuses, newest first, with the poster's
  /// profile attached for the name and avatar.
  static Future<List<StatusItem>> fetchStatuses() async {
    _requireConfigured();
    final now = DateTime.now().toUtc().toIso8601String();
    final rows = await _client
        .from('statuses')
        .select()
        .gt('expires_at', now)
        .order('created_at', ascending: false);
    final items = (rows as List)
        .map((e) => StatusItem.fromMap(e as Map<String, dynamic>))
        .toList();
    final out = <StatusItem>[];
    final cache = <String, Profile?>{};
    for (final item in items) {
      cache.putIfAbsent(item.userId, () => null);
      Profile? profile = cache[item.userId];
      if (profile == null) {
        profile = await fetchProfile(item.userId);
        cache[item.userId] = profile;
      }
      out.add(item.copyWith(profile: profile));
    }
    return out;
  }

  /// Post a text status (expires 24h after posting — the
  /// database default sets expires_at).
  static Future<StatusItem> postTextStatus(String body) async {
    _requireConfigured();
    final uid = _client.auth.currentUser!.id;
    final inserted = await _client.from('statuses').insert({
      'user_id': uid,
      'kind': 'text',
      'body': body.trim(),
    }).select();
    return StatusItem.fromMap(
        (inserted as List).first as Map<String, dynamic>);
  }

  /// Post a photo status. The file is compressed by the caller
  /// (image_picker maxWidth/maxHeight + quality) and must be
  /// ≤ 5 MB, like a photo message.
  static Future<StatusItem> postImageStatus(
    File file, {
    String? caption,
  }) async {
    _requireConfigured();
    final size = await file.length();
    if (size > maxPhotoBytes) throw MediaTooLargeError('image');
    final uid = _client.auth.currentUser!.id;
    final path =
        '$uid/status-${DateTime.now().millisecondsSinceEpoch}.jpg';
    final bytes = await file.readAsBytes();
    await _client.storage.from('chat-media').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: false,
          ),
        );
    final url = _client.storage.from('chat-media').getPublicUrl(path);
    final inserted = await _client.from('statuses').insert({
      'user_id': uid,
      'kind': 'image',
      'body': caption?.trim().isEmpty == true ? null : caption?.trim(),
      'media_url': url,
    }).select();
    return StatusItem.fromMap(
        (inserted as List).first as Map<String, dynamic>);
  }

  /// Delete one of my own statuses (admins may delete any —
  /// the RLS policy enforces both).
  static Future<void> deleteStatus(String statusId) async {
    _requireConfigured();
    await _client.from('statuses').delete().eq('id', statusId);
  }

  // ---------------------------------------------------------- messages

  /// Latest messages of a chat, oldest first for the list view.
  static Future<List<ChatMessage>> fetchMessages(
    String chatId, {
    int limit = 100,
  }) async {
    _requireConfigured();
    final rows = await _client
        .from('messages')
        .select()
        .eq('chat_id', chatId)
        .order('created_at', ascending: false)
        .limit(limit);
    final list = (rows as List)
        .map((e) => ChatMessage.fromMap(e as Map<String, dynamic>))
        .toList();
    return list.reversed.toList();
  }

  /// Send a text message. Returns the inserted row.
  static Future<ChatMessage> sendText(String chatId, String body) async {
    _requireConfigured();
    final uid = _client.auth.currentUser!.id;
    final inserted = await _client.from('messages').insert({
      'chat_id': chatId,
      'sender_id': uid,
      'kind': 'text',
      'body': body.trim(),
    }).select();
    return ChatMessage.fromMap(
        (inserted as List).first as Map<String, dynamic>);
  }

  /// Mark a message as read by the signed-in user (read ticks).
  static Future<void> markRead(String chatId, String messageId) async {
    _requireConfigured();
    final uid = _client.auth.currentUser!.id;
    await _client.from('chat_members').update(
        {'last_read_message_id': messageId}).eq('chat_id', chatId).eq(
            'user_id', uid);
  }

  /// Soft-delete one of my own messages (admins may delete any —
  /// the RLS policy enforces both).
  static Future<void> deleteMessage(String messageId) async {
    _requireConfigured();
    await _client.from('messages').update(
        {'deleted_at': DateTime.now().toUtc().toIso8601String()}).eq(
            'id', messageId);
  }

  /// Forward a message to another chat: a new row with the same
  /// content (text or the same media URL — no re-upload).
  /// Returns the inserted row.
  static Future<ChatMessage> forwardMessage(
    String targetChatId,
    ChatMessage message,
  ) async {
    _requireConfigured();
    final uid = _client.auth.currentUser!.id;
    final inserted = await _client.from('messages').insert({
      'chat_id': targetChatId,
      'sender_id': uid,
      'kind': message.kind,
      'body': message.body,
      'media_url': message.mediaUrl,
      'media_size_bytes': message.mediaSizeBytes,
      'duration_sec': message.durationSec,
    }).select();
    return ChatMessage.fromMap(
        (inserted as List).first as Map<String, dynamic>);
  }

  /// Leave a chat: remove my own membership row (the chat and
  /// its messages stay for the other members). RLS allows a
  /// user to delete their own membership.
  static Future<void> leaveChat(String chatId) async {
    _requireConfigured();
    final uid = _client.auth.currentUser!.id;
    await _client
        .from('chat_members')
        .delete()
        .eq('chat_id', chatId)
        .eq('user_id', uid);
  }

  /// Subscribe to new messages in one chat. Returns the channel;
  /// the caller must call `await channel.unsubscribe()` when the
  /// screen closes. [onMessage] receives each INSERTed row.
  static RealtimeChannel subscribeToChat(
    String chatId,
    void Function(ChatMessage message) onMessage,
  ) {
    _requireConfigured();
    final channel = _client.channel('chat-$chatId');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'chat_id',
            value: chatId,
          ),
          callback: (payload) {
            final row = payload.newRecord;
            if (row.isEmpty) return;
            onMessage(ChatMessage.fromMap(row));
          },
        )
        .subscribe();
    return channel;
  }

  // ---------------------------------------------------------- media
  // Phase 3. The size caps protect the 1 GB free storage (PLAN §3):
  // video ≤ 10 MB (~30-60 s, 720p max), PDF ≤ 10 MB, photo ≤ 5 MB
  // (compressed on the phone first), voice has no cap (tiny files).
  // A video over the cap is compressed on the phone first (Build 4,
  // MediaService.compressVideoForUpload) and only refused when it
  // is still over 10 MB after compression. Uploads go to the
  // 'chat-media' bucket under <my-user-id>/<message-uuid>.<ext> so
  // the storage RLS policy can check ownership from the path alone.

  static const int maxVideoBytes = 10 * 1024 * 1024;
  static const int maxPdfBytes = 10 * 1024 * 1024;
  static const int maxPhotoBytes = 5 * 1024 * 1024;

  /// Upload [file] and insert the media message row.
  /// The size caps protect the 1 GB free storage (PLAN §3):
  /// a file above its cap throws [MediaTooLargeError] and the UI
  /// shows a Pashto message — nothing is uploaded, nothing is
  /// silently failed. Uploads go to 'chat-media' under
  /// <my-user-id>/<unique-name>.<ext> so the storage RLS policy
  /// can check ownership from the path alone.
  static Future<ChatMessage> sendMedia({
    required String chatId,
    required File file,
    required String kind, // voice | video | pdf | image
    required String fileName,
    String? caption,
    int? durationSec,
  }) async {
    _requireConfigured();
    final cap = switch (kind) {
      'video' => maxVideoBytes,
      'pdf' => maxPdfBytes,
      'image' => maxPhotoBytes,
      _ => maxVideoBytes, // voice: tiny files, same generous cap
    };
    final size = await file.length();
    if (size > cap) throw MediaTooLargeError(kind);

    final uid = _client.auth.currentUser!.id;
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : 'bin';
    final unique =
        '${DateTime.now().millisecondsSinceEpoch}_${uid.substring(0, 8)}.$ext';
    final path = '$uid/$unique';
    final bytes = await file.readAsBytes();
    await _client.storage.from('chat-media').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: lookupMimeType(fileName) ?? 'application/octet-stream',
            upsert: false,
          ),
        );
    final url = _client.storage.from('chat-media').getPublicUrl(path);
    final inserted = await _client.from('messages').insert({
      'chat_id': chatId,
      'sender_id': uid,
      'kind': kind,
      'body': caption?.trim().isEmpty == true ? fileName : (caption ?? fileName),
      'media_url': url,
      'media_size_bytes': size,
      'duration_sec': durationSec,
    }).select();
    return ChatMessage.fromMap(
        (inserted as List).first as Map<String, dynamic>);
  }
}

/// Thrown by [ChatService.sendMedia] when the file is above its
/// per-kind size cap. The UI turns [kind] into a Pashto message.
class MediaTooLargeError implements Exception {
  const MediaTooLargeError(this.kind);
  final String kind; // video | pdf | image
}
