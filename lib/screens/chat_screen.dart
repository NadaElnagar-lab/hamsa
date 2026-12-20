import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/app_user.dart';
import '../models/chat.dart';
import '../models/message.dart';
import '../models/sticker.dart';
import '../providers/auth_provider.dart';
import '../providers/block_provider.dart';
import '../providers/connectivity_provider.dart';
import '../services/user_service.dart';
import '../widgets/block_dialog.dart';
import '../services/call_service.dart';
import '../services/chat_service.dart';
import '../services/smart_reply_service.dart';
import '../services/storage_service.dart';
import '../widgets/avatar.dart';
import '../widgets/message_bubble.dart';
import '../widgets/offline_banner.dart';
import '../widgets/pastel_background.dart';
import '../widgets/responsive.dart';
import '../widgets/smart_reply_bar.dart';
import '../widgets/state_views.dart';
import '../widgets/sticker_picker.dart';
import '../widgets/translate_sheet.dart';
import '../widgets/user_builder.dart';
import 'call_screen.dart';
import 'profile_screen.dart';
import 'scan_translate_screen.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  const ChatScreen({super.key, required this.chatId});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _picker = ImagePicker();
  late final ChatService _chats;
  late final SmartReplyService _smart;
  late final AppUser _me;
  late final Stream<Chat?> _chatStream;
  late Stream<List<Message>> _msgStream;

  bool _showStickers = false;
  bool _uploading = false;
  bool _hasText = false;
  List<String> _suggestions = [];
  String? _lastSuggestedFor;
  final Set<String> _marked = {};

  @override
  void initState() {
    super.initState();
    _chats = context.read<ChatService>();
    _smart = context.read<SmartReplyService>();
    _me = context.read<AuthProvider>().profile!;
    _chatStream = _chats.watchChat(widget.chatId);
    _msgStream = _chats.watchMessages(widget.chatId);
    _input.addListener(() {
      final has = _input.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ side effects
  void _afterMessages(Chat chat, List<Message> msgs) {
    final unread = msgs
        .where((m) => m.senderId != _me.uid && !m.readBy.contains(_me.uid) && !_marked.contains(m.id))
        .toList();
    if (unread.isNotEmpty || chat.unreadFor(_me.uid) > 0) {
      _marked.addAll(unread.map((m) => m.id));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _chats.markRead(chat.id, _me.uid, unread).catchError((_) {});
      });
    }
    if (msgs.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeSuggest(msgs));
    }
  }

  Future<void> _maybeSuggest(List<Message> msgsDesc) async {
    final newest = msgsDesc.first;
    if (newest.id == _lastSuggestedFor) return;
    _lastSuggestedFor = newest.id;
    if (newest.senderId == _me.uid || newest.type != MessageType.text) {
      if (_suggestions.isNotEmpty && mounted) setState(() => _suggestions = []);
      return;
    }
    final convo = msgsDesc.where((m) => m.type == MessageType.text).take(10).toList().reversed.toList();
    final s = await _smart.suggest(convo, _me.uid);
    if (mounted && _lastSuggestedFor == newest.id) setState(() => _suggestions = s);
  }

  // ---------------------------------------------------------------- sending
  void _sendText(Chat chat, [String? override]) {
    final text = (override ?? _input.text).trim();
    if (text.isEmpty) return;
    if (override == null) _input.clear();
    setState(() => _suggestions = []);
    _chats
        .send(chat: chat, sender: _me, type: MessageType.text, text: text)
        .catchError((_) => showSnack('Message could not be delivered.'));
  }

  void _sendSticker(Chat chat, Sticker s) {
    setState(() => _showStickers = false);
    _chats
        .send(chat: chat, sender: _me, type: MessageType.sticker, mediaUrl: s.url)
        .catchError((_) => showSnack('Sticker failed to send.'));
  }

  Future<void> _pickImage(Chat chat, ImageSource source) async {
    final x = await _picker.pickImage(source: source, imageQuality: 70, maxWidth: 1400);
    if (x == null || !mounted) return;
    if (!context.read<ConnectivityProvider>().isOnline) {
      showSnack('You are offline — photos need a connection.');
      return;
    }
    setState(() => _uploading = true);
    try {
      final url = await context.read<StorageService>().uploadChatImage(chat.id, File(x.path));
      await _chats.send(chat: chat, sender: _me, type: MessageType.image, mediaUrl: url);
    } catch (_) {
      showSnack('Could not send the photo. Try again.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _attachMenu(Chat chat) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.photo_library_rounded, color: AppColors.lavenderDark),
            title: const Text('Photo from gallery'),
            onTap: () { Navigator.pop(ctx); _pickImage(chat, ImageSource.gallery); },
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_rounded, color: AppColors.lavenderDark),
            title: const Text('Take a photo'),
            onTap: () { Navigator.pop(ctx); _pickImage(chat, ImageSource.camera); },
          ),
          ListTile(
            leading: const Icon(Icons.document_scanner_rounded, color: AppColors.lavenderDark),
            title: const Text('Scan text & translate'),
            onTap: () async {
              Navigator.pop(ctx);
              final t = await Navigator.push<String>(context, slideRoute(const ScanTranslateScreen(pickMode: true)));
              if (t != null && t.isNotEmpty) _input.text = t;
            },
          ),
        ]),
      ),
    );
  }

  // ------------------------------------------------------------------ calls
  Future<void> _call(Chat chat, bool video, String title) async {
    if (!context.read<ConnectivityProvider>().isOnline) {
      showSnack('You need an internet connection to call.');
      return;
    }
    final calls = context.read<CallService>();
    try {
      final id = await calls.startCall(chat: chat, me: _me, isVideo: video, chatName: title);
      if (!mounted) return;
      await Navigator.push(
        context,
        slideRoute(CallScreen(callId: id, isVideo: video, isGroup: chat.isGroup, me: _me)),
      );
      await calls.endCall(id).catchError((_) {});
    } catch (_) {
      showSnack('Could not start the call.');
    }
  }

  // ---------------------------------------------------------------- dialogs
  void _messageActions(Chat chat, Message m) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          if (m.type == MessageType.text) ...[
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: const Text('Copy'),
              onTap: () { Clipboard.setData(ClipboardData(text: m.text)); Navigator.pop(ctx); showSnack('Copied'); },
            ),
            ListTile(
              leading: const Icon(Icons.translate_rounded),
              title: const Text('Translate'),
              onTap: () { Navigator.pop(ctx); showTranslateSheet(context, m.text); },
            ),
          ],
          if (m.senderId == _me.uid)
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: Color(0xFFD98A8A)),
              title: const Text('Delete'),
              onTap: () { Navigator.pop(ctx); _chats.deleteMessage(chat.id, m.id).catchError((_) => showSnack('Could not delete.')); },
            ),
        ]),
      ),
    );
  }

  void _viewImage(String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog.fullscreen(
        backgroundColor: Colors.black87,
        child: Stack(children: [
          Center(child: InteractiveViewer(child: CachedNetworkImage(imageUrl: url))),
          SafeArea(child: IconButton(icon: const Icon(Icons.close_rounded, color: Colors.white), onPressed: () => Navigator.pop(context))),
        ]),
      ),
    );
  }

  void _groupInfo(Chat chat) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.all(18),
              child: Text(chat.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            ),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final id in chat.members)
                  UserBuilder(
                    uid: id,
                    builder: (_, u) => ListTile(
                      leading: UserAvatar(photoUrl: u?.photoUrl, name: u?.name ?? '?'),
                      title: Text(u?.name ?? '…'),
                      subtitle: id == chat.createdBy ? const Text('Admin') : null,
                      onTap: () { Navigator.pop(ctx); Navigator.push(context, slideRoute(ProfileScreen(uid: id))); },
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  try {
                    await _chats.leaveGroup(chat.id, _me.uid);
                    if (mounted) Navigator.pop(context);
                  } catch (_) {
                    showSnack('Could not leave the group.');
                  }
                },
                icon: const Icon(Icons.exit_to_app_rounded),
                label: const Text('Leave group'),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------- build
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Chat?>(
      stream: _chatStream,
      builder: (context, snap) {
        final chat = snap.data;
        return Scaffold(
          appBar: _appBar(chat),
          body: PastelBackground(
            child: SafeArea(
              child: ResponsiveCenter(
                maxWidth: 820,
                child: chat == null
                    ? (snap.hasError
                        ? ErrorRetry(message: 'Could not open this chat.', onRetry: () => setState(() {}))
                        : const LoadingView())
                    : _body(chat),
              ),
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _appBar(Chat? chat) {
    Widget title;
    String callTitle = '';
    if (chat == null) {
      title = const Text('Chat');
    } else if (chat.isGroup) {
      callTitle = chat.name;
      title = InkWell(
        onTap: () => _groupInfo(chat),
        child: Row(children: [
          UserAvatar(name: chat.name, radius: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(chat.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
              Text('${chat.members.length} members', style: const TextStyle(fontSize: 12, color: AppColors.textSoft)),
            ]),
          ),
        ]),
      );
    } else {
      final other = chat.otherMember(_me.uid);
      title = UserBuilder(
        uid: other,
        builder: (_, u) => InkWell(
          onTap: () => Navigator.push(context, slideRoute(ProfileScreen(uid: other))),
          child: Row(children: [
            UserAvatar(photoUrl: u?.photoUrl, name: u?.name ?? '?', radius: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(u?.name ?? '…', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
          ]),
        ),
      );
      callTitle = _me.name;
    }
    return AppBar(
      titleSpacing: 0,
      title: title,
      actions: chat == null
          ? null
          : [
              IconButton(tooltip: 'Voice call', icon: const Icon(Icons.call_rounded), onPressed: () => _call(chat, false, callTitle)),
              IconButton(tooltip: 'Video call', icon: const Icon(Icons.videocam_rounded), onPressed: () => _call(chat, true, callTitle)),
              if (!chat.isGroup)
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v != 'block') return;
                    final users = await context.read<UserService>().getUsers([chat.otherMember(_me.uid)]);
                    if (users.isEmpty || !mounted) return;
                    if (await confirmAndBlock(context, users.first) && mounted) Navigator.pop(context);
                  },
                  itemBuilder: (_) => const [PopupMenuItem(value: 'block', child: Text('Block user'))],
                ),
            ],
    );
  }

  Widget _body(Chat chat) {
    final blockedByMe = !chat.isGroup && context.watch<BlockProvider>().isBlocked(chat.otherMember(_me.uid));
    return Column(
      children: [
        const OfflineBanner(),
        Expanded(child: _messages(chat)),
        if (_uploading) const LinearProgressIndicator(minHeight: 3, color: AppColors.lavender),
        if (blockedByMe)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: AppColors.lavenderSoft,
            child: const Text('You blocked this user. Unblock them from your profile to chat again.',
                textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSoft)),
          )
        else ...[
          SmartReplyBar(suggestions: _suggestions, onSelected: (s) => _sendText(chat, s)),
          _inputBar(chat),
        ],
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          child: _showStickers
              ? SizedBox(height: 280, child: StickerPicker(onSelected: (s) => _sendSticker(chat, s)))
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Widget _messages(Chat chat) {
    return StreamBuilder<List<Message>>(
      stream: _msgStream,
      builder: (context, snap) {
        if (snap.hasError) {
          return ErrorRetry(
            message: 'Could not load messages.',
            onRetry: () => setState(() => _msgStream = _chats.watchMessages(chat.id)),
          );
        }
        if (!snap.hasData) return const LoadingView();
        final msgs = snap.data!;
        _afterMessages(chat, msgs);
        if (msgs.isEmpty) {
          return const EmptyState(icon: Icons.waving_hand_rounded, title: 'Say hello 👋', subtitle: 'Your messages will appear here.');
        }
        final others = chat.members.length - 1;
        return ListView.builder(
          reverse: true,
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: msgs.length,
          itemBuilder: (_, i) {
            final m = msgs[i];
            final older = i + 1 < msgs.length ? msgs[i + 1] : null;
            final showDay = older == null || !sameDay(older.createdAt, m.createdAt);
            return Column(children: [
              if (showDay) _DayChip(dayLabel(m.createdAt)),
              MessageBubble(
                message: m,
                isMine: m.senderId == _me.uid,
                showSender: chat.isGroup,
                otherMembers: others,
                onLongPress: () => _messageActions(chat, m),
                onImageTap: _viewImage,
              ),
            ]);
          },
        );
      },
    );
  }

  Widget _inputBar(Chat chat) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.lavenderDark), onPressed: () => _attachMenu(chat)),
          IconButton(
            icon: Icon(_showStickers ? Icons.keyboard_rounded : Icons.emoji_emotions_outlined, color: AppColors.lavenderDark),
            onPressed: () {
              FocusScope.of(context).unfocus();
              setState(() => _showStickers = !_showStickers);
            },
          ),
          Expanded(
            child: TextField(
              controller: _input,
              minLines: 1,
              maxLines: 5,
              maxLength: 2000,
              textInputAction: TextInputAction.newline,
              onTap: () { if (_showStickers) setState(() => _showStickers = false); },
              decoration: const InputDecoration(hintText: 'Message…', counterText: '', isDense: true),
            ),
          ),
          const SizedBox(width: 6),
          AnimatedScale(
            scale: _hasText ? 1 : 0.85,
            duration: const Duration(milliseconds: 180),
            child: IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: _hasText ? AppColors.lavenderDark : AppColors.lavenderSoft,
                foregroundColor: Colors.white,
              ),
              onPressed: _hasText ? () => _sendText(chat) : null,
              icon: const Icon(Icons.send_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  final String label;
  const _DayChip(this.label);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: AppColors.lavenderSoft, borderRadius: BorderRadius.circular(14)),
          child: Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textSoft)),
        ),
      );
}
