import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';
import '../models/blocked_user.dart';

class BlockService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _blocked(String uid) =>
      _db.collection('users').doc(uid).collection('blocked');

  Stream<List<BlockedUser>> watchBlocked(String uid) => _blocked(uid)
      .snapshots()
      .map((s) => s.docs.map(BlockedUser.fromDoc).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())));

  /// Blocks [other] and, in the same atomic batch, removes the friendship
  /// (both sides) and any pending friend requests between the two users.
  Future<void> block(AppUser me, AppUser other) {
    final users = _db.collection('users');
    final requests = _db.collection('friend_requests');
    final batch = _db.batch();
    batch.set(_blocked(me.uid).doc(other.uid), {
      'name': other.name,
      'photoUrl': other.photoUrl,
      'userCode': other.userCode,
      'since': FieldValue.serverTimestamp(),
    });
    batch.delete(users.doc(me.uid).collection('friends').doc(other.uid));
    batch.delete(users.doc(other.uid).collection('friends').doc(me.uid));
    batch.delete(requests.doc('${me.uid}_${other.uid}'));
    batch.delete(requests.doc('${other.uid}_${me.uid}'));
    return batch.commit();
  }

  Future<void> unblock(String me, String other) => _blocked(me).doc(other).delete();
}
