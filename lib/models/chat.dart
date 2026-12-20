import 'package:cloud_firestore/cloud_firestore.dart';

class Chat {
  final String id;
  final List<String> members;
  final bool isGroup;
  final String name;
  final String? photoUrl;
  final String createdBy;
  final String lastMessage;
  final String lastMessageType;
  final String lastSenderId;
  final String lastSenderName;
  final DateTime? lastMessageAt;
  final Map<String, int> unread;

  const Chat({
    required this.id,
    required this.members,
    required this.isGroup,
    this.name = '',
    this.photoUrl,
    this.createdBy = '',
    this.lastMessage = '',
    this.lastMessageType = 'text',
    this.lastSenderId = '',
    this.lastSenderName = '',
    this.lastMessageAt,
    this.unread = const {},
  });

  factory Chat.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Chat(
      id: d.id,
      members: List<String>.from(m['members'] ?? const []),
      isGroup: (m['isGroup'] ?? false) as bool,
      name: (m['name'] ?? '') as String,
      photoUrl: m['photoUrl'] as String?,
      createdBy: (m['createdBy'] ?? '') as String,
      lastMessage: (m['lastMessage'] ?? '') as String,
      lastMessageType: (m['lastMessageType'] ?? 'text') as String,
      lastSenderId: (m['lastSenderId'] ?? '') as String,
      lastSenderName: (m['lastSenderName'] ?? '') as String,
      lastMessageAt: (m['lastMessageAt'] as Timestamp?)?.toDate(),
      unread: ((m['unread'] as Map?) ?? const {})
          .map((k, v) => MapEntry(k as String, (v as num).toInt())),
    );
  }

  int unreadFor(String uid) => unread[uid] ?? 0;

  String otherMember(String me) =>
      members.firstWhere((u) => u != me, orElse: () => me);

  String preview(String me) {
    final who = lastSenderId == me
        ? 'You: '
        : (isGroup && lastSenderName.isNotEmpty ? '$lastSenderName: ' : '');
    switch (lastMessageType) {
      case 'image':
        return '$who📷 Photo';
      case 'sticker':
        return '$who🎭 Sticker';
      default:
        return '$who$lastMessage';
    }
  }
}
