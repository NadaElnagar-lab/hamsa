import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';
import '../models/chat.dart';
import '../models/message.dart';

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _chats => _db.collection('chats');

  static String directChatId(String a, String b) {
    final ids = [a, b]..sort();
    return ids.join('_');
  }

  // ------------------------------------------------------------------ chats
  Stream<List<Chat>> watchChats(String uid) => _chats
      .where('members', arrayContains: uid)
      .snapshots()
      .map((s) {
        final list = s.docs.map(Chat.fromDoc).toList();
        // sorted on the client to avoid needing a composite index
        list.sort((a, b) => (b.lastMessageAt ?? DateTime.now())
            .compareTo(a.lastMessageAt ?? DateTime.now()));
        return list;
      });

  Stream<Chat?> watchChat(String chatId) =>
      _chats.doc(chatId).snapshots().map((d) => d.exists ? Chat.fromDoc(d) : null);

  /// Idempotent: the id is deterministic and the written fields never change.
  Future<String> openDirectChat(String me, String other) async {
    final id = directChatId(me, other);
    await _chats.doc(id).set({
      'members': [me, other]..sort(),
      'isGroup': false,
    }, SetOptions(merge: true));
    return id;
  }

  Future<String> createGroup({
    required String me,
    required String name,
    required List<String> members,
  }) async {
    final ref = _chats.doc();
    await ref.set({
      'members': {me, ...members}.toList(),
      'isGroup': true,
      'name': name.trim(),
      'photoUrl': null,
      'createdBy': me,
      'createdAt': FieldValue.serverTimestamp(),
      'lastMessage': 'Group created',
      'lastMessageType': 'text',
      'lastSenderId': me,
      'lastSenderName': '',
      'lastMessageAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> leaveGroup(String chatId, String uid) =>
      _chats.doc(chatId).update({'members': FieldValue.arrayRemove([uid])});

  // --------------------------------------------------------------- messages
  Stream<List<Message>> watchMessages(String chatId, {int limit = 80}) => _chats
      .doc(chatId)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots(includeMetadataChanges: true)
      .map((s) => s.docs.map(Message.fromDoc).toList());

  /// Writes the message and updates the chat summary + unread counters atomically.
  /// Works offline: Firestore queues the batch and syncs it when back online.
  Future<void> send({
    required Chat chat,
    required AppUser sender,
    required MessageType type,
    String text = '',
    String? mediaUrl,
  }) {
    final chatRef = _chats.doc(chat.id);
    final msgRef = chatRef.collection('messages').doc();
    final batch = _db.batch();
    batch.set(msgRef, {
      'senderId': sender.uid,
      'senderName': sender.name,
      'type': type.name,
      'text': text,
      'mediaUrl': mediaUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'readBy': [sender.uid],
    });
    batch.update(chatRef, {
      'lastMessage': text,
      'lastMessageType': type.name,
      'lastSenderId': sender.uid,
      'lastSenderName': sender.name,
      'lastMessageAt': FieldValue.serverTimestamp(),
      for (final m in chat.members.where((m) => m != sender.uid))
        'unread.$m': FieldValue.increment(1),
    });
    return batch.commit();
  }

  /// Read receipts: adds [me] to readBy of every unread message and resets the badge.
  Future<void> markRead(String chatId, String me, List<Message> unread) {
    final chatRef = _chats.doc(chatId);
    final batch = _db.batch();
    for (final m in unread.take(200)) {
      batch.update(chatRef.collection('messages').doc(m.id), {
        'readBy': FieldValue.arrayUnion([me])
      });
    }
    batch.update(chatRef, {'unread.$me': 0});
    return batch.commit();
  }

  Future<void> deleteMessage(String chatId, String messageId) =>
      _chats.doc(chatId).collection('messages').doc(messageId).delete();
}
