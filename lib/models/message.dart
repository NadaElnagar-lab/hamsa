import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageType { text, image, sticker }

MessageType _parseType(String? s) =>
    MessageType.values.firstWhere((e) => e.name == s, orElse: () => MessageType.text);

class Message {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final MessageType type;
  final String? mediaUrl;
  final DateTime createdAt;
  final List<String> readBy;

  /// True while the message is only stored locally (device offline / not yet acked).
  final bool isPending;

  const Message({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.type,
    required this.createdAt,
    required this.readBy,
    this.mediaUrl,
    this.isPending = false,
  });

  factory Message.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Message(
      id: d.id,
      senderId: (m['senderId'] ?? '') as String,
      senderName: (m['senderName'] ?? '') as String,
      text: (m['text'] ?? '') as String,
      type: _parseType(m['type'] as String?),
      mediaUrl: m['mediaUrl'] as String?,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      readBy: List<String>.from(m['readBy'] ?? const []),
      isPending: d.metadata.hasPendingWrites,
    );
  }
}
