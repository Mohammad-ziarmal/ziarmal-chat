// Premium card widgets (Build 5) — one shared luxurious look
// for the chat list, group rows, contact rows and status rows:
// rounded card (18), soft shadow, avatar with a coloured ring,
// bold name, muted last-message preview, time on the right and
// a teal unread-count badge. Same functionality everywhere —
// only the visual design is premium. Colours follow the app
// theme: teal / navy / amber (never WhatsApp green).

import 'package:flutter/material.dart';

import '../theme.dart';

/// Avatar with a thin coloured ring (teal for people, amber
/// for groups). Shows the photo when [imageUrl] is set, a
/// [icon] in a teal circle, or the [fallback] letter.
class RingAvatar extends StatelessWidget {
  const RingAvatar({
    super.key,
    this.imageUrl,
    this.fallback,
    this.icon,
    this.radius = 28,
    this.ringColor = AppColors.teal,
  });

  final String? imageUrl;
  final String? fallback;
  final IconData? icon;
  final double radius;
  final Color ringColor;

  @override
  Widget build(BuildContext context) {
    final Widget avatar = icon != null
        ? CircleAvatar(
            radius: radius,
            backgroundColor: AppColors.teal,
            child: Icon(icon, color: Colors.white, size: radius),
          )
        : CircleAvatar(
            radius: radius,
            backgroundImage:
                imageUrl != null ? NetworkImage(imageUrl!) : null,
            child: imageUrl == null
                ? Text(fallback ?? '؟',
                    style: TextStyle(fontSize: radius * 0.7))
                : null,
          );
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: ringColor, width: 2),
      ),
      child: avatar,
    );
  }
}

/// One chat row in the chat list — premium card.
/// [unreadCount] > 0 makes the name/time/preview bold, the time
/// teal, and shows the teal count badge.
class ChatListCard extends StatelessWidget {
  const ChatListCard({
    super.key,
    required this.title,
    this.preview,
    this.time = '',
    this.unreadCount = 0,
    this.isGroup = false,
    this.avatarUrl,
    this.fallback,
    this.muted = false,
    this.pinned = false,
    required this.onTap,
    this.onLongPress,
  });

  final String title;
  final String? preview;
  final String time;
  final int unreadCount;
  final bool isGroup;
  final String? avatarUrl;
  final String? fallback;

  /// Muted chats show a small muted icon next to the time.
  final bool muted;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// Pinned chats show a small pin icon next to the time.
  final bool pinned;

  @override
  Widget build(BuildContext context) {
    final hasUnread = unreadCount > 0;
    final mutedColor = Theme.of(context).textTheme.bodySmall?.color;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              RingAvatar(
                imageUrl: isGroup ? null : avatarUrl,
                fallback: fallback,
                icon: isGroup ? Icons.group : null,
                ringColor:
                    isGroup ? AppColors.amber : AppColors.teal,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: hasUnread
                                  ? FontWeight.bold
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (pinned)
                          const Padding(
                            padding: EdgeInsets.only(right: 4),
                            child: Icon(Icons.push_pin,
                                size: 14, color: AppColors.teal),
                          ),
                        if (muted)
                          const Padding(
                            padding: EdgeInsets.only(right: 4),
                            child: Icon(Icons.volume_off,
                                size: 14, color: Colors.grey),
                          ),
                        Text(
                          time,
                          style: TextStyle(
                            fontSize: 12,
                            color: hasUnread ? AppColors.teal : mutedColor,
                            fontWeight: hasUnread
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            preview ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              color: mutedColor,
                              fontWeight: hasUnread
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                        if (hasUnread) ...[
                          const SizedBox(width: 8),
                          Container(
                            constraints: const BoxConstraints(
                              minWidth: 22,
                              minHeight: 22,
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.teal,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Text(
                              unreadCount > 99 ? '99+' : '$unreadCount',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One contact / group row — premium card with the same avatar
/// ring and layout as [ChatListCard]. When [selected] is not
/// null a check indicator is shown (group member picker).
class ContactCard extends StatelessWidget {
  const ContactCard({
    super.key,
    required this.title,
    this.subtitle,
    this.avatarUrl,
    this.fallback,
    this.icon,
    this.selected,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? avatarUrl;
  final String? fallback;
  final IconData? icon;
  final bool? selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mutedColor = Theme.of(context).textTheme.bodySmall?.color;
    final isSelected = selected == true;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: isSelected
            ? const BorderSide(color: AppColors.teal, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              RingAvatar(
                imageUrl: icon != null ? null : avatarUrl,
                fallback: fallback,
                icon: icon,
                ringColor:
                    icon != null ? AppColors.amber : AppColors.teal,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: mutedColor),
                      ),
                    ],
                  ],
                ),
              ),
              if (selected != null) ...[
                const SizedBox(width: 8),
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color:
                        isSelected ? AppColors.teal : Colors.transparent,
                    border: Border.all(
                      color: isSelected ? AppColors.teal : Colors.grey,
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check,
                          size: 16, color: Colors.white)
                      : null,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
