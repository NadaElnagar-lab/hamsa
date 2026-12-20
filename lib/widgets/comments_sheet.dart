import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/comment.dart';
import '../models/post.dart';
import '../providers/auth_provider.dart';
import '../providers/block_provider.dart';
import '../services/post_service.dart';
import '../services/user_service.dart';
import 'avatar.dart';
import 'state_views.dart';

/// Comments on a post. Only the author and the author's friends can write.
Future<void> showCommentsSheet(BuildContext context, Post post) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (_) => _CommentsSheet(post: post),
  );
}

class _CommentsSheet extends StatefulWidget {
  final Post post;
  const _CommentsSheet({required this.post});
  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final _input = TextEditingController();
  late Stream<List<Comment>> _comments;
  late final Stream<bool> _isFriend;
  late final String _me;

  @override
  void initState() {
    super.initState();
    _me = context.read<AuthProvider>().uid!;
    _comments = context.read<PostService>().watchComments(widget.post.id);
    _isFriend = context.read<UserService>().watchIsFriend(_me, widget.post.authorId);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    final me = context.read<AuthProvider>().profile;
    if (text.isEmpty || me == null) return;
    _input.clear();
    context
        .read<PostService>()
        .addComment(widget.post, me, text)
        .catchError((_) => showSnack("Couldn't post your comment."));
  }

  @override
  Widget build(BuildContext context) {
    final blocked = context.watch<BlockProvider>().blockedIds;
    final h = MediaQuery.of(context).size.height;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SizedBox(
          height: h * 0.72,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(width: 42, height: 4, decoration: BoxDecoration(color: AppColors.lavenderSoft, borderRadius: BorderRadius.circular(4))),
              const Padding(
                padding: EdgeInsets.all(14),
                child: Text('Comments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              ),
              Expanded(
                child: StreamBuilder<List<Comment>>(
                  stream: _comments,
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return ErrorRetry(
                        message: 'Could not load comments.',
                        onRetry: () => setState(() =>
                            _comments = context.read<PostService>().watchComments(widget.post.id)),
                      );
                    }
                    if (!snap.hasData) return const LoadingView();
                    final list = snap.data!.where((c) => !blocked.contains(c.authorId)).toList();
                    if (list.isEmpty) {
                      return const EmptyState(
                          icon: Icons.mode_comment_outlined,
                          title: 'No comments yet',
                          subtitle: 'Be the first to say something kind.');
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final c = list[i];
                        final canDelete = c.authorId == _me || widget.post.authorId == _me;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              UserAvatar(photoUrl: c.authorPhoto, name: c.authorName, radius: 17),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                      color: AppColors.bg, borderRadius: BorderRadius.circular(16)),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(c.authorName,
                                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                      Text(c.text,
                                          textDirection: isRtlText(c.text) ? TextDirection.rtl : TextDirection.ltr),
                                      Text(chatTime(c.createdAt),
                                          style: const TextStyle(fontSize: 10.5, color: AppColors.textSoft)),
                                    ],
                                  ),
                                ),
                              ),
                              if (canDelete)
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textSoft),
                                  onPressed: () => context
                                      .read<PostService>()
                                      .deleteComment(widget.post.id, c.id)
                                      .catchError((_) => showSnack("Couldn't delete the comment.")),
                                ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              StreamBuilder<bool>(
                stream: _isFriend,
                builder: (context, snap) {
                  final can = widget.post.authorId == _me || (snap.data ?? false);
                  if (!can) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Only friends can comment on this post.',
                          style: TextStyle(color: AppColors.textSoft)),
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _input,
                            maxLength: 500,
                            minLines: 1,
                            maxLines: 3,
                            onSubmitted: (_) => _send(),
                            decoration: const InputDecoration(
                                hintText: 'Write a comment…', counterText: '', isDense: true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          style: IconButton.styleFrom(backgroundColor: AppColors.lavenderDark),
                          onPressed: _send,
                          icon: const Icon(Icons.send_rounded),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
