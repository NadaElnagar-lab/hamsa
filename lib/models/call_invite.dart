import 'package:cloud_firestore/cloud_firestore.dart';

class CallInvite {
  final String id;
  final String callerId;
  final String callerName;
  final String chatId;
  final String chatName;
  final bool isVideo;
  final bool isGroup;
  final List<String> members;
  final List<String> ringingFor;
  final DateTime? createdAt;

  const CallInvite({
    required this.id,
    required this.callerId,
    required this.callerName,
    required this.chatId,
    required this.chatName,
    required this.isVideo,
    required this.isGroup,
    required this.members,
    required this.ringingFor,
    this.createdAt,
  });

  factory CallInvite.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return CallInvite(
      id: d.id,
      callerId: (m['callerId'] ?? '') as String,
      callerName: (m['callerName'] ?? '') as String,
      chatId: (m['chatId'] ?? '') as String,
      chatName: (m['chatName'] ?? '') as String,
      isVideo: (m['isVideo'] ?? true) as bool,
      isGroup: (m['isGroup'] ?? false) as bool,
      members: List<String>.from(m['members'] ?? const []),
      ringingFor: List<String>.from(m['ringingFor'] ?? const []),
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
