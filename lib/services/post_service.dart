import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';
import '../models/comment.dart';
import '../models/post.dart';
import 'storage_service.dart';

class PostService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final StorageService _storage = StorageService();
  CollectionReference<Map<String, dynamic>> get _posts => _db.collection('posts');

  // ------------------------------------------------------------------ posts
  Future<void> createPost(AppUser author, String text, {String? imageUrl}) => _posts.add({
        'authorId': author.uid,
        'authorName': author.name,
        'authorPhoto': author.photoUrl,
        'text': text.trim(),
        'imageUrl': imageUrl,
        'likes': <String>[],
        'commentsCount': 0, // maintained by Cloud Functions
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> deletePost(Post p) async {
    final comments = await _posts.doc(p.id).collection('comments').limit(400).get();
    final batch = _db.batch();
    for (final c in comments.docs) {
      batch.delete(c.reference);
    }
    batch.delete(_posts.doc(p.id));
    await batch.commit();
    if (p.imageUrl != null) await _storage.deleteByUrl(p.imageUrl!);
  }

  /// Like / unlike. arrayUnion / arrayRemove are atomic on the server, and the
  /// local cache applies them immediately so the heart turns red at once.
  Future<void> toggleLike(Post p, String uid) => _posts.doc(p.id).update({
        'likes': p.likes.contains(uid)
            ? FieldValue.arrayRemove([uid])
            : FieldValue.arrayUnion([uid])
      });

  Stream<List<Post>> watchUserPosts(String uid) => _posts
      .where('authorId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map((s) => s.docs.map(Post.fromDoc).toList());

  /// One equality query per author (max 40). Equality queries are what the
  /// security rules can verify against the block list; a failing author
  /// (e.g. someone who blocked me) is skipped instead of breaking the feed.
  Stream<List<Post>> watchFeed(List<String> authorIds) {
    final ids = authorIds.take(40).toList();
    final latest = <String, List<Post>>{};
    final subs = <StreamSubscription>[];
    late final StreamController<List<Post>> controller;

    void emit() {
      final all = latest.values.expand((e) => e).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      controller.add(all.take(80).toList());
    }

    controller = StreamController<List<Post>>(
      onListen: () {
        if (ids.isEmpty) {
          controller.add(<Post>[]);
          return;
        }
        for (final id in ids) {
          subs.add(_posts
              .where('authorId', isEqualTo: id)
              .orderBy('createdAt', descending: true)
              .limit(15)
              .snapshots()
              .listen((s) {
            latest[id] = s.docs.map(Post.fromDoc).toList();
            emit();
          }, onError: (_) {
            latest[id] = [];
            emit();
          }));
        }
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
      },
    );
    return controller.stream;
  }

  // --------------------------------------------------------------- comments
  Stream<List<Comment>> watchComments(String postId) => _posts
      .doc(postId)
      .collection('comments')
      .orderBy('createdAt')
      .limit(150)
      .snapshots()
      .map((s) => s.docs.map(Comment.fromDoc).toList());

  Future<void> addComment(Post post, AppUser me, String text) =>
      _posts.doc(post.id).collection('comments').add({
        'authorId': me.uid,
        'authorName': me.name,
        'authorPhoto': me.photoUrl,
        'text': text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> deleteComment(String postId, String commentId) =>
      _posts.doc(postId).collection('comments').doc(commentId).delete();
}
