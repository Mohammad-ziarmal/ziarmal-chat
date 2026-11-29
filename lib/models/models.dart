// Chat data models — one class per table in chat-migration.sql.
// All fromMap constructors are null-tolerant: a missing column
// (older row, partial select) must never crash the app.

/// A user profile (public.profiles). id == Supabase Auth user id.
class Profile {
  const Profile({
    required this.id,
    required this.displayName,
    this.phone,
    this.avatarUrl,
    this.faculty,
    this.department,
    this.createdAt,
  });

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: (m['id'] as String?) ?? '',
        displayName: (m['display_name'] as String?) ?? '',
        phone: m['phone'] as String?,
        avatarUrl: m['avatar_url'] as String?,
        faculty: m['faculty'] as String?,
        department: m['department'] as String?,
        createdAt: m['created_at'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'display_name': displayName,
        'phone': phone,
        'avatar_url': avatarUrl,
        'faculty': faculty,
        'department': department,
      };

  final String id;
  final String displayName;
  final String? phone;
  final String? avatarUrl;
  final String? faculty;
  final String? department;
  final String? createdAt;

  /// First letter for the avatar circle (Pashto-safe: first rune).
  String get initial =>
      displayName.isEmpty ? '؟' : String.fromCharCode(displayName.runes.first);
}

/// One status post (public.statuses, Build 5).
/// kind: 'text' (body holds the text) or 'image' (media_url holds
/// the chat-media photo URL, body is an optional caption).
/// A status is shown only while expires_at is in the future
/// (24 hours after posting); the table keeps the expired rows,
/// the app filters them out.
class StatusItem {
  const StatusItem({
    required this.id,
    required this.userId,
    required this.kind,
    this.body,
    this.mediaUrl,
    this.createdAt,
    this.expiresAt,
    this.profile,
  });

  factory StatusItem.fromMap(Map<String, dynamic> m) => StatusItem(
        id: (m['id'] as String?) ?? '',
        userId: (m['user_id'] as String?) ?? '',
        kind: (m['kind'] as String?) ?? 'text',
        body: m['body'] as String?,
        mediaUrl: m['media_url'] as String?,
        createdAt: m['created_at'] as String?,
        expiresAt: m['expires_at'] as String?,
      );

  final String id;
  final String userId;
  final String kind; // text | image
  final String? body;
  final String? mediaUrl;
  final String? createdAt;
  final String? expiresAt;

  /// Joined by ChatService when status lists are shown.
  final Profile? profile;

  bool get isImage => kind == 'image';

  StatusItem copyWith({Profile? profile}) => StatusItem(
        id: id,
        userId: userId,
        kind: kind,
        body: body,
        mediaUrl: mediaUrl,
        createdAt: createdAt,
        expiresAt: expiresAt,
        profile: profile ?? this.profile,
      );

  /// True while the 24-hour window has not passed.
  bool get isLive {
    final exp = DateTime.tryParse(expiresAt ?? '');
    if (exp == null) return true;
    return exp.isAfter(DateTime.now().toUtc());
  }
}

/// A conversation (public.chats).
class ChatItem {
  const ChatItem({
    required this.id,
    required this.type,
    this.title,
    this.createdBy,
    this.createdAt,
    this.lastMessage,
    this.lastMessageAt,
    this.otherProfile,
    this.unreadCount = 0,
  });

  factory ChatItem.fromMap(Map<String, dynamic> m) => ChatItem(
        id: (m['id'] as String?) ?? '',
        type: (m['type'] as String?) ?? 'private',
        title: m['title'] as String?,
        createdBy: m['created_by'] as String?,
        createdAt: m['created_at'] as String?,
      );

  final String id;
  final String type; // 'private' | 'group'
  final String? title;
  final String? createdBy;
  final String? createdAt;

  /// Filled in by ChatService, not by the table.
  final ChatMessage? lastMessage;
  final String? lastMessageAt;

  /// Messages from others newer than my last read message
  /// (Build 5 — the unread-count badge on the chat card).
  final int unreadCount;

  /// For private chats: the other member's profile (for the title
  /// and avatar). For groups this stays null and [title] is used.
  final Profile? otherProfile;

  bool get isGroup => type == 'group';

  ChatItem copyWith({
    ChatMessage? lastMessage,
    String? lastMessageAt,
    Profile? otherProfile,
    int? unreadCount,
  }) =>
      ChatItem(
        id: id,
        type: type,
        title: title,
        createdBy: createdBy,
        createdAt: createdAt,
        lastMessage: lastMessage ?? this.lastMessage,
        lastMessageAt: lastMessageAt ?? this.lastMessageAt,
        otherProfile: otherProfile ?? this.otherProfile,
        unreadCount: unreadCount ?? this.unreadCount,
      );
}

/// A membership row (public.chat_members).
class ChatMember {
  const ChatMember({
    required this.chatId,
    required this.userId,
    this.role = 'member',
    this.lastReadMessageId,
    this.profile,
  });

  factory ChatMember.fromMap(Map<String, dynamic> m) => ChatMember(
        chatId: (m['chat_id'] as String?) ?? '',
        userId: (m['user_id'] as String?) ?? '',
        role: (m['role'] as String?) ?? 'member',
        lastReadMessageId: m['last_read_message_id'] as String?,
      );

  final String chatId;
  final String userId;
  final String role;
  final String? lastReadMessageId;

  /// Joined by ChatService when member lists are shown.
  final Profile? profile;

  bool get isAdmin => role == 'admin';
}

/// One message (public.messages).
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.kind,
    this.body,
    this.mediaUrl,
    this.mediaSizeBytes = 0,
    this.durationSec,
    this.createdAt,
    this.editedAt,
    this.deletedAt,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> m) => ChatMessage(
        id: (m['id'] as String?) ?? '',
        chatId: (m['chat_id'] as String?) ?? '',
        senderId: (m['sender_id'] as String?) ?? '',
        kind: (m['kind'] as String?) ?? 'text',
        body: m['body'] as String?,
        mediaUrl: m['media_url'] as String?,
        mediaSizeBytes: (m['media_size_bytes'] as num?)?.toInt() ?? 0,
        durationSec: (m['duration_sec'] as num?)?.toInt(),
        createdAt: m['created_at'] as String?,
        editedAt: m['edited_at'] as String?,
        deletedAt: m['deleted_at'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'chat_id': chatId,
        'sender_id': senderId,
        'kind': kind,
        'body': body,
        'media_url': mediaUrl,
        'media_size_bytes': mediaSizeBytes,
        'duration_sec': durationSec,
      };

  final String id;
  final String chatId;
  final String senderId;
  final String kind; // text | voice | video | pdf | image
  final String? body;
  final String? mediaUrl;
  final int mediaSizeBytes;
  final int? durationSec;
  final String? createdAt;
  final String? editedAt;
  final String? deletedAt;

  bool get isDeleted => deletedAt != null;
  bool get isText => kind == 'text';
  bool get isMedia => kind != 'text';

  /// Short preview for the chat list (never shows a deleted body).
  String preview(bool isPashto) {
    if (isDeleted) return isPashto ? 'دا پیغام ړنګ شو.' : 'This message was deleted.';
    switch (kind) {
      case 'voice':
        return isPashto ? 'غږیز پیغام' : 'Voice message';
      case 'video':
        return isPashto ? 'ویډیو' : 'Video';
      case 'pdf':
        return isPashto ? 'PDF سند' : 'PDF document';
      case 'image':
        return isPashto ? 'انځور' : 'Photo';
      default:
        return body ?? '';
    }
  }
}
