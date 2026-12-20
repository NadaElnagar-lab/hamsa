import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/message.dart';
import 'fade_slide_in.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  final bool isMine;
  final bool showSender;
  final int otherMembers;
  final VoidCallback? onLongPress;
  final void Function(String url)? onImageTap;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.otherMembers,
    this.showSender = false,
    this.onLongPress,
    this.onImageTap,
  });

  bool get _isRead =>
      message.readBy.where((u) => u != message.senderId).length >= max(otherMembers, 1);

  @override
  Widget build(BuildContext context) {
    final maxW = min(MediaQuery.of(context).size.width * 0.76, 420.0);
    return FadeSlideIn(
      duration: const Duration(milliseconds: 260),
      dy: 8,
      child: Align(
        alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
        child: GestureDetector(
          onLongPress: onLongPress,
          child: Container(
            constraints: BoxConstraints(maxWidth: maxW),
            margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 10),
            child: Column(
              crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (showSender && !isMine)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 2),
                    child: Text(message.senderName,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.lavenderDark)),
                  ),
                _content(context),
                Padding(
                  padding: const EdgeInsets.only(top: 2, left: 6, right: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(formatTime(message.createdAt),
                          style: const TextStyle(fontSize: 10.5, color: AppColors.textSoft)),
                      if (isMine) ...[const SizedBox(width: 4), _statusIcon()],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusIcon() {
    if (message.isPending) {
      return const Icon(Icons.schedule_rounded, size: 13, color: AppColors.textSoft);
    }
    return Icon(
      _isRead ? Icons.done_all_rounded : Icons.done_rounded,
      size: 15,
      color: _isRead ? AppColors.readBlue : AppColors.textSoft,
    );
  }

  Widget _content(BuildContext context) {
    switch (message.type) {
      case MessageType.sticker:
        return CachedNetworkImage(
          imageUrl: message.mediaUrl ?? '',
          width: 140,
          fit: BoxFit.contain,
          placeholder: (_, __) => const SizedBox(width: 140, height: 100),
          errorWidget: (_, __, ___) => const Icon(Icons.broken_image_rounded, color: AppColors.textSoft),
        );
      case MessageType.image:
        return GestureDetector(
          onTap: () => onImageTap?.call(message.mediaUrl ?? ''),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: CachedNetworkImage(
              imageUrl: message.mediaUrl ?? '',
              width: 220,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                  width: 220, height: 160, color: AppColors.lavenderSoft,
                  child: const Center(child: CircularProgressIndicator(strokeWidth: 2))),
              errorWidget: (_, __, ___) => Container(
                  width: 220, height: 120, color: AppColors.lavenderSoft,
                  child: const Icon(Icons.broken_image_rounded, color: AppColors.textSoft)),
            ),
          ),
        );
      case MessageType.text:
        final rtl = isRtlText(message.text);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isMine ? const Color(0xFFDCD2FB) : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft: Radius.circular(isMine ? 20 : 6),
              bottomRight: Radius.circular(isMine ? 6 : 20),
            ),
            boxShadow: [
              BoxShadow(color: AppColors.lavender.withAlpha(40), blurRadius: 8, offset: const Offset(0, 2)),
            ],
          ),
          child: Text(
            message.text,
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            style: const TextStyle(fontSize: 15.5, height: 1.35),
          ),
        );
    }
  }
}
