import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';
import '../models/friend_request.dart';

class UserService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _users => _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _requests => _db.collection('friend_requests');

  // ---------------------------------------------------------------- profile
  CollectionReference<Map<String, dynamic>> get _codes => _db.collection('userCodes');

  /// Creates the profile once (never overwrites an existing one).
  /// The shareable ID is reserved in `userCodes/{code}`; because that document
  /// can only be created (never updated), two users can never get the same ID.
  Future<void> createProfile({required String uid, required String name, required String email}) async {
    final ref = _users.doc(uid);
    final existing = await ref.get(const GetOptions(source: Source.server));
    if (existing.exists) return;
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    for (var i = 0; i < 8; i++) {
      final code = List.generate(8, (_) => chars[rnd.nextInt(chars.length)]).join();
      final batch = _db.batch();
      batch.set(_codes.doc(code), {'uid': uid});
      batch.set(ref, {
        'uid': uid,
        'name': name.trim(),
        'email': email,
        'userCode': code,
        'bio': '',
        'photoUrl': null,
        'fcmTokens': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
      });
      try {
        await batch.commit();
        return;
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied') rethrow; // code already taken -> try another
      }
    }
    throw Exception('Could not generate a unique ID');
  }

  Stream<AppUser?> watchUser(String uid) =>
      _users.doc(uid).snapshots().map((d) => d.exists ? AppUser.fromDoc(d) : null);

  /// Returns null if the ID does not exist OR that user blocked me.
  Future<AppUser?> findByCode(String code) async {
    final c = await _codes.doc(code.trim().toUpperCase()).get();
    final uid = c.data()?['uid'] as String?;
    if (uid == null) return null;
    try {
      final d = await _users.doc(uid).get();
      return d.exists ? AppUser.fromDoc(d) : null;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }

  /// Profiles are read one by one (the rules do not allow listing users).
  Future<List<AppUser>> getUsers(List<String> ids) async {
    final res = await Future.wait(ids.map((id) async {
      try {
        final d = await _users.doc(id).get();
        return d.exists ? AppUser.fromDoc(d) : null;
      } catch (_) {
        return null;
      }
    }));
    final out = res.whereType<AppUser>().toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return out;
  }

  Future<void> updateProfile(String uid, {String? name, String? bio, String? photoUrl}) {
    return _users.doc(uid).update({
      if (name != null) 'name': name.trim(),
      if (bio != null) 'bio': bio.trim(),
      if (photoUrl != null) 'photoUrl': photoUrl,
    });
  }

  Future<void> saveFcmToken(String uid, String token) => _users.doc(uid).set({
        'fcmTokens': FieldValue.arrayUnion([token])
      }, SetOptions(merge: true));

  Future<void> removeFcmToken(String uid, String token) => _users.doc(uid).set({
        'fcmTokens': FieldValue.arrayRemove([token])
      }, SetOptions(merge: true));

  // ---------------------------------------------------------------- friends
  Stream<List<String>> watchFriendIds(String uid) => _users
      .doc(uid)
      .collection('friends')
      .snapshots()
      .map((s) => s.docs.map((d) => d.id).toList());

  Stream<List<AppUser>> watchFriends(String uid) =>
      watchFriendIds(uid).asyncMap(getUsers);

  Stream<bool> watchIsFriend(String me, String other) => _users
      .doc(me)
      .collection('friends')
      .doc(other)
      .snapshots()
      .map((d) => d.exists);

  Stream<List<FriendRequest>> watchIncomingRequests(String uid) => _requests
      .where('to', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs.map(FriendRequest.fromDoc).toList());

  /// Returns a human readable result message.
  Future<String> sendFriendRequest(AppUser me, AppUser target) async {
    if (me.uid == target.uid) return "That's your own ID 😄";
    final already = await _users.doc(me.uid).collection('friends').doc(target.uid).get();
    if (already.exists) return 'You are already friends.';
    final reverse = await _requests.doc('${target.uid}_${me.uid}').get();
    if (reverse.exists) return '${target.name} already sent you a request — accept it from the Requests list.';
    try {
      await _requests.doc('${me.uid}_${target.uid}').set({
        'from': me.uid,
        'to': target.uid,
        'fromName': me.name,
        'fromPhoto': me.photoUrl,
        'fromCode': me.userCode,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      return "Couldn't send the request.";
    }
    return 'Request sent to ${target.name} ✨';
  }

  Future<void> acceptRequest(FriendRequest r) async {
    final batch = _db.batch();
    final since = FieldValue.serverTimestamp();
    batch.set(_users.doc(r.to).collection('friends').doc(r.from), {'since': since});
    batch.set(_users.doc(r.from).collection('friends').doc(r.to), {'since': since});
    batch.delete(_requests.doc(r.id));
    await batch.commit();
  }

  Future<void> declineRequest(FriendRequest r) => _requests.doc(r.id).delete();

  Future<void> removeFriend(String me, String other) async {
    final batch = _db.batch();
    batch.delete(_users.doc(me).collection('friends').doc(other));
    batch.delete(_users.doc(other).collection('friends').doc(me));
    await batch.commit();
  }
}
