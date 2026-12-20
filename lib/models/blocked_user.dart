import 'package:cloud_firestore/cloud_firestore.dart';

/// Snapshot stored in users/{me}/blocked/{uid} at the moment of blocking,
/// so the "Blocked users" list can be shown without reading the other profile.
class BlockedUser {
  final String uid;
  final String name;
  final String? photoUrl;
  final String userCode;
  final DateTime? since;

  const BlockedUser({
    required this.uid,
    required this.name,
    required this.userCode,
    this.photoUrl,
    this.since,
  });

  factory BlockedUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return BlockedUser(
      uid: d.id,
      name: (m['name'] ?? 'User') as String,
      photoUrl: m['photoUrl'] as String?,
      userCode: (m['userCode'] ?? '') as String,
      since: (m['since'] as Timestamp?)?.toDate(),
    );
  }
}
