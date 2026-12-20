import 'package:cloud_firestore/cloud_firestore.dart';

class FriendRequest {
  final String id; // "<fromUid>_<toUid>"
  final String from;
  final String to;
  final String fromName;
  final String? fromPhoto;
  final String fromCode;
  final DateTime? createdAt;

  const FriendRequest({
    required this.id,
    required this.from,
    required this.to,
    required this.fromName,
    required this.fromCode,
    this.fromPhoto,
    this.createdAt,
  });

  factory FriendRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return FriendRequest(
      id: d.id,
      from: (m['from'] ?? '') as String,
      to: (m['to'] ?? '') as String,
      fromName: (m['fromName'] ?? '') as String,
      fromPhoto: m['fromPhoto'] as String?,
      fromCode: (m['fromCode'] ?? '') as String,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
