import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/post.dart';
import 'avatar.dart';
import 'fade_slide_in.dart';
import 'image_viewer.dart';

const likeRed = Color(0xFFE53935);

class PostCard extends StatelessWidget {
  final Post post;
  final String myUid;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback? onDelete;
  final VoidCallback? onAuthorTap;

  const PostCard({
    super.key,
    required this.post,
    required this.myUid,
    required this.onLike,
    required this.onComment,
    this.onDelete,
    this.onAuthorTap,
  });

  @override
  Widget build(BuildContext context) {
    final liked = post.likes.contains(myUid);
    return FadeSlideIn(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: AppColors.lavender.withAlpha(35), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: onAuthorTap,
                  child: UserAvatar(photoUrl: post.authorPhoto, name: post.authorName, radius: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: onAuthorTap,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(post.authorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('${dayLabel(post.createdAt)} · ${formatTime(post.createdAt)}',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSoft)),
                      ],
                    ),
                  ),
                ),
                if (onDelete != null)
                  IconButton(
                    key: const Key('delete_post'),
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.textSoft),
                  ),
              ],
            ),
            if (post.text.isNotEmpty) ...[
              const SizedBox(height: 10),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  post.text,
                  textDirection: isRtlText(post.text) ? TextDirection.rtl : TextDirection.ltr,
                  style: const TextStyle(fontSize: 16, height: 1.45),
                ),
              ),
            ],
            if (post.imageUrl != null) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => showImageViewer(context, post.imageUrl!),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: CachedNetworkImage(
                    imageUrl: post.imageUrl!,
                    width: double.infinity,
                    height: 240,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                        height: 240,
                        color: AppColors.lavenderSoft,
                        child: const Center(child: CircularProgressIndicator(strokeWidth: 2))),
                    errorWidget: (_, __, ___) => Container(
                        height: 120,
                        color: AppColors.lavenderSoft,
                        child: const Icon(Icons.broken_image_rounded, color: AppColors.textSoft)),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 6),
            Row(
              children: [
                InkWell(
                  key: const Key('like_button'),
                  borderRadius: BorderRadius.circular(20),
                  onTap: onLike,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Row(
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                          child: Icon(
                            liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            key: ValueKey(liked),
                            color: liked ? likeRed : AppColors.textSoft,
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text('${post.likes.length}',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, color: liked ? likeRed : AppColors.text)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  key: const Key('comment_button'),
                  borderRadius: BorderRadius.circular(20),
                  onTap: onComment,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Row(
                      children: [
                        const Icon(Icons.mode_comment_outlined, color: AppColors.textSoft, size: 21),
                        const SizedBox(width: 6),
                        Text('${post.commentsCount}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
