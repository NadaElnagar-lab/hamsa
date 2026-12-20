import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/app_user.dart';
import '../models/friend_request.dart';
import '../providers/auth_provider.dart';
import '../services/chat_service.dart';
import '../services/user_service.dart';
import '../widgets/avatar.dart';
import '../widgets/block_dialog.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/pastel_background.dart';
import '../widgets/responsive.dart';
import '../widgets/state_views.dart';
import 'chat_screen.dart';
import 'profile_screen.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});
  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _code = TextEditingController();
  late Stream<List<AppUser>> _friends;
  late Stream<List<FriendRequest>> _requests;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    final users = context.read<UserService>();
    final uid = context.read<AuthProvider>().uid!;
    _friends = users.watchFriends(uid);
    _requests = users.watchIncomingRequests(uid);
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _find(AppUser me) async {
    final code = _code.text.trim();
    if (code.length < 6) return showSnack('Enter the 8-character ID.');
    FocusScope.of(context).unfocus();
    setState(() => _searching = true);
    try {
      final users = context.read<UserService>();
      final found = await users.findByCode(code).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (found == null) {
        showSnack('No one has that ID. Double-check it.');
      } else if (found.uid == me.uid) {
        showSnack("That's your own ID 😄");
      } else {
        final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(children: [
              UserAvatar(photoUrl: found.photoUrl, name: found.name),
              const SizedBox(width: 12),
              Expanded(child: Text(found.name, overflow: TextOverflow.ellipsis)),
            ]),
            content: Text(found.bio.isEmpty ? 'Send a friend request?' : found.bio),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add friend')),
            ],
          ),
        );
        if (ok == true) {
          final msg = await users.sendFriendRequest(me, found);
          showSnack(msg);
          _code.clear();
        }
      }
    } catch (_) {
      showSnack("Couldn't search right now. Check your connection and retry.");
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _openChat(AppUser friend) async {
    final me = context.read<AuthProvider>().uid!;
    final id = await context.read<ChatService>().openDirectChat(me, friend.uid);
    if (mounted) Navigator.push(context, slideRoute(ChatScreen(chatId: id)));
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().profile!;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Friends', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 26))),
      body: PastelBackground(
        child: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              FadeSlideIn(child: _MyIdCard(code: me.userCode)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _code,
                      textCapitalization: TextCapitalization.characters,
                      maxLength: 8,
                      onSubmitted: (_) => _find(me),
                      decoration: const InputDecoration(
                          hintText: "Friend's ID", prefixIcon: Icon(Icons.tag_rounded), counterText: ''),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _searching ? null : () => _find(me),
                    child: _searching
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.person_add_alt_1_rounded),
                  ),
                ],
              ),
              StreamBuilder<List<FriendRequest>>(
                stream: _requests,
                builder: (context, snap) {
                  final list = snap.data ?? const <FriendRequest>[];
                  if (list.isEmpty) return const SizedBox.shrink();
                  final users = context.read<UserService>();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionTitle('Requests'),
                      for (final r in list)
                        FadeSlideIn(
                          child: _CardTile(
                            leading: UserAvatar(photoUrl: r.fromPhoto, name: r.fromName),
                            title: r.fromName,
                            subtitle: 'wants to be your friend',
                            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                              IconButton(
                                icon: const Icon(Icons.close_rounded, color: Color(0xFFE79A9A)),
                                onPressed: () => users.declineRequest(r),
                              ),
                              IconButton(
                                icon: const Icon(Icons.check_circle_rounded, color: Color(0xFF7CCBA6), size: 30),
                                onPressed: () async {
                                  try {
                                    await users.acceptRequest(r);
                                    showSnack('You and ${r.fromName} are friends now 💜');
                                  } catch (_) {
                                    showSnack('Could not accept. Try again.');
                                  }
                                },
                              ),
                            ]),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const _SectionTitle('Your friends'),
              StreamBuilder<List<AppUser>>(
                stream: _friends,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return ErrorRetry(
                      message: 'Could not load friends.',
                      onRetry: () => setState(() => _friends =
                          context.read<UserService>().watchFriends(me.uid)),
                    );
                  }
                  if (!snap.hasData) {
                    return const Padding(padding: EdgeInsets.all(30), child: LoadingView());
                  }
                  final list = snap.data!;
                  if (list.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.only(top: 20),
                      child: EmptyState(
                        icon: Icons.favorite_border_rounded,
                        title: 'No friends yet',
                        subtitle: 'Share your ID above or enter a friend\'s ID.',
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (final f in list)
                        FadeSlideIn(
                          child: _CardTile(
                            onTap: () => _openChat(f),
                            leading: UserAvatar(photoUrl: f.photoUrl, name: f.name),
                            title: f.name,
                            subtitle: f.bio.isEmpty ? 'Tap to chat' : f.bio,
                            trailing: PopupMenuButton<String>(
                              onSelected: (v) async {
                                if (v == 'profile') {
                                  Navigator.push(context, slideRoute(ProfileScreen(uid: f.uid)));
                                } else if (v == 'block') {
                                  await confirmAndBlock(context, f);
                                } else {
                                  final ok = await showDialog<bool>(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                                      title: Text('Remove ${f.name}?'),
                                      content: const Text('You will no longer be friends. You can add each other again later.'),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
                                      ],
                                    ),
                                  );
                                  if (ok == true && context.mounted) {
                                    await context.read<UserService>().removeFriend(me.uid, f.uid);
                                  }
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'profile', child: Text('View profile')),
                                PopupMenuItem(value: 'remove', child: Text('Remove friend')),
                                PopupMenuItem(value: 'block', child: Text('Block')),
                              ],
                            ),
                          ),
                        ),
                    ],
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

class _MyIdCard extends StatelessWidget {
  final String code;
  const _MyIdCard({required this.code});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(colors: [AppColors.lavender, AppColors.pink]),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your ID', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(code, style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 4)),
                ),
                const SizedBox(height: 2),
                const Text('Send this to friends so they can add you',
                    style: TextStyle(color: Colors.white, fontSize: 12)),
              ],
            ),
          ),
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.lavenderDark),
            icon: const Icon(Icons.copy_rounded),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
              showSnack('ID copied');
            },
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 8),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      );
}

class _CardTile extends StatelessWidget {
  final Widget leading;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  const _CardTile({required this.leading, required this.title, required this.subtitle, this.trailing, this.onTap});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: AppColors.lavender.withAlpha(30), blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          onTap: onTap,
          leading: leading,
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textSoft)),
          trailing: trailing,
        ),
      );
}
