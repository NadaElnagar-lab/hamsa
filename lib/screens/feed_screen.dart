import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rxdart/rxdart.dart';
import '../core/routes.dart';
import '../core/utils.dart';
import '../models/post.dart';
import '../providers/auth_provider.dart';
import '../providers/block_provider.dart';
import '../widgets/comments_sheet.dart';
import '../services/post_service.dart';
import '../services/user_service.dart';
import '../widgets/pastel_background.dart';
import '../widgets/post_card.dart';
import '../widgets/post_composer.dart';
import '../widgets/responsive.dart';
import '../widgets/state_views.dart';
import 'profile_screen.dart';

/// Written "thoughts" from you and your friends.
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});
  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  late Stream<List<Post>> _stream;
  late final String _uid;

  Stream<List<Post>> _build() {
    final users = context.read<UserService>();
    final posts = context.read<PostService>();
    return users
        .watchFriendIds(_uid)
        .switchMap((ids) => posts.watchFeed([_uid, ...ids]));
  }

  @override
  void initState() {
    super.initState();
    _uid = context.read<AuthProvider>().uid!;
    _stream = _build();
  }

  void _compose() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFFFAF7FF),
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: SafeArea(child: PostComposer(onPosted: () => Navigator.pop(ctx))),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final posts = context.read<PostService>();
    final blocked = context.watch<BlockProvider>().blockedIds;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Thoughts', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 26))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _compose,
        icon: const Icon(Icons.edit_rounded),
        label: const Text('Write'),
      ),
      body: PastelBackground(
        child: ResponsiveCenter(
          child: StreamBuilder<List<Post>>(
            stream: _stream,
            builder: (context, snap) {
              if (snap.hasError) {
                return ErrorRetry(
                    message: 'Could not load thoughts.',
                    onRetry: () => setState(() => _stream = _build()));
              }
              if (!snap.hasData) return const LoadingView();
              final list = snap.data!.where((p) => !blocked.contains(p.authorId)).toList();
              if (list.isEmpty) {
                return const EmptyState(
                  icon: Icons.auto_stories_rounded,
                  title: 'Nothing here yet',
                  subtitle: 'Write your first thought — only words, no noise.',
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.only(top: 4, bottom: 90),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final p = list[i];
                  return PostCard(
                    post: p,
                    myUid: _uid,
                    onLike: () => posts.toggleLike(p, _uid),
                    onComment: () => showCommentsSheet(context, p),
                    onDelete: p.authorId == _uid
                        ? () => posts.deletePost(p).catchError((_) => showSnack("Couldn't delete the post."))
                        : null,
                    onAuthorTap: () => Navigator.push(context, slideRoute(ProfileScreen(uid: p.authorId))),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
