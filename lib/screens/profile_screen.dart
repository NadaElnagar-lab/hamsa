import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/app_user.dart';
import '../models/post.dart';
import '../providers/auth_provider.dart';
import '../providers/block_provider.dart';
import '../services/block_service.dart';
import '../services/chat_service.dart';
import '../services/post_service.dart';
import '../services/storage_service.dart';
import '../services/user_service.dart';
import '../widgets/avatar.dart';
import '../widgets/block_dialog.dart';
import '../widgets/comments_sheet.dart';
import '../widgets/pastel_background.dart';
import '../widgets/post_card.dart';
import '../widgets/post_composer.dart';
import '../widgets/responsive.dart';
import '../widgets/state_views.dart';
import 'blocked_users_screen.dart';
import 'chat_screen.dart';

/// [uid] == null  -> my own (editable) profile. Otherwise someone else's profile.
class ProfileScreen extends StatefulWidget {
  final String? uid;
  const ProfileScreen({super.key, this.uid});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final String _me;
  late final String _target;
  late Stream<AppUser?> _user;
  late Stream<List<Post>> _posts;
  Stream<bool>? _isFriend;
  bool _uploading = false;

  bool get _mine => _target == _me;

  @override
  void initState() {
    super.initState();
    _me = context.read<AuthProvider>().uid!;
    _target = widget.uid ?? _me;
    final users = context.read<UserService>();
    _user = users.watchUser(_target);
    _posts = context.read<PostService>().watchUserPosts(_target);
    if (!_mine) _isFriend = users.watchIsFriend(_me, _target);
  }

  Future<void> _changePhoto() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 800);
    if (x == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      final url = await context.read<StorageService>().uploadAvatar(_me, File(x.path));
      if (!mounted) return;
      await context.read<UserService>().updateProfile(_me, photoUrl: url);
    } catch (_) {
      showSnack('Could not upload the photo. Check your connection.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _edit(AppUser u) async {
    final name = TextEditingController(text: u.name);
    final bio = TextEditingController(text: u.bio);
    final save = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Edit profile'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, maxLength: 40, decoration: const InputDecoration(hintText: 'Name')),
            const SizedBox(height: 8),
            TextField(controller: bio, maxLength: 120, maxLines: 3, decoration: const InputDecoration(hintText: 'About you')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (save == true && name.text.trim().isNotEmpty && mounted) {
      await context.read<UserService>().updateProfile(_me, name: name.text, bio: bio.text);
    }
  }

  Future<void> _unblock(AppUser u) async {
    try {
      await context.read<BlockService>().unblock(_me, u.uid);
      showSnack('${u.name} is unblocked');
    } catch (_) {
      showSnack("Couldn't unblock right now.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final postsService = context.read<PostService>();
    final iBlockedThem = !_mine && context.watch<BlockProvider>().isBlocked(_target);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(_mine ? 'Profile' : '', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 26)),
        actions: [
          if (_mine)
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () => context.read<AuthProvider>().signOut(),
            )
          else if (!iBlockedThem)
            StreamBuilder<AppUser?>(
              stream: _user,
              builder: (context, snap) {
                final u = snap.data;
                if (u == null) return const SizedBox.shrink();
                return PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'block' && await confirmAndBlock(context, u) && context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                  itemBuilder: (_) => const [PopupMenuItem(value: 'block', child: Text('Block user'))],
                );
              },
            ),
        ],
      ),
      body: PastelBackground(
        child: ResponsiveCenter(
          child: StreamBuilder<AppUser?>(
            stream: _user,
            builder: (context, snap) {
              if (snap.hasError) {
                return _mine
                    ? ErrorRetry(
                        message: 'Could not load your profile.',
                        onRetry: () => setState(() => _user = context.read<UserService>().watchUser(_target)))
                    : const EmptyState(
                        icon: Icons.lock_outline_rounded,
                        title: "This profile isn't available");
              }
              final u = snap.data;
              if (u == null) return const LoadingView();
              return ListView(
                padding: const EdgeInsets.only(bottom: 30),
                children: [
                  const SizedBox(height: 6),
                  Center(
                    child: Stack(
                      children: [
                        UserAvatar(photoUrl: u.photoUrl, name: u.name, radius: 52),
                        if (_mine)
                          Positioned(
                            right: 0, bottom: 0,
                            child: GestureDetector(
                              onTap: _uploading ? null : _changePhoto,
                              child: CircleAvatar(
                                radius: 17,
                                backgroundColor: AppColors.lavenderDark,
                                child: _uploading
                                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                    : const Icon(Icons.camera_alt_rounded, size: 17, color: Colors.white),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(child: Text(u.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900))),
                  if (u.bio.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(32, 6, 32, 0),
                      child: Text(u.bio, textAlign: TextAlign.center,
                          textDirection: isRtlText(u.bio) ? TextDirection.rtl : TextDirection.ltr,
                          style: const TextStyle(color: AppColors.textSoft)),
                    ),
                  const SizedBox(height: 10),
                  if (_mine) ...[
                    Center(
                      child: ActionChip(
                        avatar: const Icon(Icons.tag_rounded, size: 18),
                        label: Text('ID: ${u.userCode}', style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: u.userCode));
                          showSnack('ID copied');
                        },
                      ),
                    ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        TextButton.icon(onPressed: () => _edit(u), icon: const Icon(Icons.edit_rounded, size: 18), label: const Text('Edit profile')),
                        TextButton.icon(
                          onPressed: () => Navigator.push(context, slideRoute(const BlockedUsersScreen())),
                          icon: const Icon(Icons.block_rounded, size: 18),
                          label: const Text('Blocked users'),
                        ),
                      ],
                    ),
                    const PostComposer(),
                  ] else if (iBlockedThem)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(children: [
                        const Text('You blocked this user.', style: TextStyle(color: AppColors.textSoft)),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () => _unblock(u),
                          icon: const Icon(Icons.lock_open_rounded),
                          label: const Text('Unblock'),
                        ),
                      ]),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: StreamBuilder<bool>(
                        stream: _isFriend,
                        builder: (context, s) {
                          final friend = s.data ?? false;
                          return friend
                              ? FilledButton.icon(
                                  icon: const Icon(Icons.chat_bubble_rounded),
                                  label: const Text('Message'),
                                  onPressed: () async {
                                    final id = await context.read<ChatService>().openDirectChat(_me, u.uid);
                                    if (context.mounted) Navigator.push(context, slideRoute(ChatScreen(chatId: id)));
                                  },
                                )
                              : OutlinedButton.icon(
                                  icon: const Icon(Icons.person_add_alt_1_rounded),
                                  label: const Text('Add friend'),
                                  onPressed: () async {
                                    final me = context.read<AuthProvider>().profile!;
                                    showSnack(await context.read<UserService>().sendFriendRequest(me, u));
                                  },
                                );
                        },
                      ),
                    ),
                  if (!iBlockedThem) ...[
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 20, 20, 4),
                      child: Text('Thoughts', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    ),
                    StreamBuilder<List<Post>>(
                      stream: _posts,
                      builder: (context, ps) {
                        if (ps.hasError) {
                          return ErrorRetry(
                            message: _mine ? 'Could not load thoughts.' : "Thoughts aren't available.",
                            onRetry: () => setState(() => _posts = postsService.watchUserPosts(_target)),
                          );
                        }
                        if (!ps.hasData) return const Padding(padding: EdgeInsets.all(30), child: LoadingView());
                        final list = ps.data!;
                        if (list.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.only(top: 12),
                            child: EmptyState(icon: Icons.edit_note_rounded, title: 'No thoughts yet'),
                          );
                        }
                        return Column(
                          children: [
                            for (final p in list)
                              PostCard(
                                post: p,
                                myUid: _me,
                                onLike: () => postsService.toggleLike(p, _me),
                                onComment: () => showCommentsSheet(context, p),
                                onDelete: p.authorId == _me
                                    ? () => postsService.deletePost(p).catchError((_) => showSnack("Couldn't delete the post."))
                                    : null,
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
