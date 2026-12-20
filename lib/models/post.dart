import 'package:cloud_firestore/cloud_firestore.dart';

class Post {
  final String id;
  final String authorId;
  final String authorName;
  final String? authorPhoto;
  final String text;
  final String? imageUrl;
  final DateTime createdAt;
  final List<String> likes;
  final int commentsCount;

  const Post({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.text,
    required this.createdAt,
    required this.likes,
    this.authorPhoto,
    this.imageUrl,
    this.commentsCount = 0,
  });

  factory Post.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Post(
      id: d.id,
      authorId: (m['authorId'] ?? '') as String,
      authorName: (m['authorName'] ?? '') as String,
      authorPhoto: m['authorPhoto'] as String?,
      text: (m['text'] ?? '') as String,
      imageUrl: m['imageUrl'] as String?,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      likes: List<String>.from(m['likes'] ?? const []),
      commentsCount: (m['commentsCount'] as num?)?.toInt() ?? 0,
    );
  }
}
