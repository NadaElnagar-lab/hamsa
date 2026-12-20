import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String userCode; // the shareable ID used to add friends
  final String? photoUrl;
  final String bio;
  final DateTime? createdAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.userCode,
    this.photoUrl,
    this.bio = '',
    this.createdAt,
  });

  factory AppUser.fromMap(Map<String, dynamic> m) => AppUser(
        uid: (m['uid'] ?? '') as String,
        name: (m['name'] ?? 'User') as String,
        email: (m['email'] ?? '') as String,
        userCode: (m['userCode'] ?? '') as String,
        photoUrl: m['photoUrl'] as String?,
        bio: (m['bio'] ?? '') as String,
        createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
      );

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) =>
      AppUser.fromMap({...?d.data(), 'uid': d.id});
}
