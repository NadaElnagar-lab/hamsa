import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/chat.dart';
import '../providers/auth_provider.dart';
import '../providers/block_provider.dart';
import '../services/chat_service.dart';
import '../widgets/avatar.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/pastel_background.dart';
import '../widgets/responsive.dart';
import '../widgets/state_views.dart';
import '../widgets/user_builder.dart';
import 'chat_screen.dart';
import 'create_group_screen.dart';
import 'scan_translate_screen.dart';

class ChatsScreen extends StatefulWidget {
  final VoidCallback onGoToFriends;
  const ChatsScreen({super.key, required this.onGoToFriends});
  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  late Stream<List<Chat>> _stream;
  late final String _uid;

  @override
  void initState() {
    super.initState();
    _uid = context.read<AuthProvider>().uid!;
    _stream = context.read<ChatService>().watchChats(_uid);
  }

  void _retry() => setState(() => _stream = context.read<ChatService>().watchChats(_uid));

  @override
  Widget build(BuildContext context) {
    final blocked = context.watch<BlockProvider>().blockedIds;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Chats', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 26)),
        actions: [
          IconButton(
            tooltip: 'Scan & translate',
            icon: const Icon(Icons.document_scanner_rounded),
            onPressed: () => Navigator.push(context, slideRoute(const ScanTranslateScreen())),
          ),
          IconButton(
            tooltip: 'New group',
            icon: const Icon(Icons.group_add_rounded),
            onPressed: () => Navigator.push(context, slideRoute(const CreateGroupScreen())),
          ),
        ],
      ),
      body: PastelBackground(
        child: ResponsiveCenter(
          child: StreamBuilder<List<Chat>>(
            stream: _stream,
            builder: (context, snap) {
              if (snap.hasError) {
                return ErrorRetry(message: 'Could not load your chats.', onRetry: _retry);
              }
              if (!snap.hasData) return const LoadingView();
              final chats = snap.data!
                  .where((c) => c.isGroup || (c.lastMessage.isNotEmpty && !blocked.contains(c.otherMember(_uid))))
                  .toList();
              if (chats.isEmpty) {
                return EmptyState(
                  icon: Icons.mark_chat_unread_rounded,
                  title: 'No chats yet',
                  subtitle: 'Add a friend with their ID, then say hi.',
                  action: FilledButton.icon(
                    onPressed: widget.onGoToFriends,
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text('Find friends'),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                itemCount: chats.length,
                itemBuilder: (_, i) => FadeSlideIn(
                  delay: Duration(milliseconds: (i * 40).clamp(0, 300)),
                  child: _ChatTile(chat: chats[i], myUid: _uid),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  final Chat chat;
  final String myUid;
  const _ChatTile({required this.chat, required this.myUid});

  @override
  Widget build(BuildContext context) {
    Widget tile(String title, String? photo) {
      final unread = chat.unreadFor(myUid);
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: AppColors.lavender.withAlpha(30), blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          onTap: () => Navigator.push(context, slideRoute(ChatScreen(chatId: chat.id))),
          leading: UserAvatar(photoUrl: photo, name: title, radius: 26),
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: unread > 0 ? FontWeight.w900 : FontWeight.w700)),
          subtitle: Text(chat.preview(myUid), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: unread > 0 ? AppColors.text : AppColors.textSoft)),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(chatTime(chat.lastMessageAt), style: const TextStyle(fontSize: 11.5, color: AppColors.textSoft)),
              const SizedBox(height: 4),
              AnimatedScale(
                scale: unread > 0 ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: AppColors.lavenderDark, borderRadius: BorderRadius.circular(12)),
                  child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (chat.isGroup) return tile(chat.name, chat.photoUrl);
    return UserBuilder(
      uid: chat.otherMember(myUid),
      builder: (_, u) => tile(u?.name ?? '…', u?.photoUrl),
    );
  }
}
