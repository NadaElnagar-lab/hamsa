import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';
import '../models/call_invite.dart';
import '../models/chat.dart';

/// Signalling for calls. The media itself is handled by the ZEGOCLOUD SDK,
/// Firestore is only used to "ring" the other members (a Cloud Function also
/// sends them an FCM push so the phone rings in the background).
class CallService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _calls => _db.collection('calls');

  Future<String> startCall({
    required Chat chat,
    required AppUser me,
    required bool isVideo,
    required String chatName,
  }) async {
    final ref = _calls.doc();
    await ref.set({
      'callerId': me.uid,
      'callerName': me.name,
      'chatId': chat.id,
      'chatName': chatName,
      'isVideo': isVideo,
      'isGroup': chat.isGroup,
      'members': chat.members,
      'ringingFor': chat.members.where((m) => m != me.uid).toList(),
      'status': 'ringing',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Stream<List<CallInvite>> watchIncoming(String uid) => _calls
      .where('ringingFor', arrayContains: uid)
      .snapshots()
      .map((s) => s.docs.map(CallInvite.fromDoc).toList());

  /// Called when the user accepts or declines: stops ringing for this user.
  Future<void> stopRinging(String callId, String uid) => _calls.doc(callId).update({
        'ringingFor': FieldValue.arrayRemove([uid])
      });

  /// Called by the caller when the call ends / is cancelled.
  Future<void> endCall(String callId) =>
      _calls.doc(callId).update({'ringingFor': <String>[], 'status': 'ended'});
}
