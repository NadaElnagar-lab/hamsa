import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/app_user.dart';
import '../providers/auth_provider.dart';
import '../services/chat_service.dart';
import '../services/user_service.dart';
import '../widgets/avatar.dart';
import '../widgets/pastel_background.dart';
import '../widgets/responsive.dart';
import '../widgets/state_views.dart';
import 'chat_screen.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});
  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _name = TextEditingController();
  final _selected = <String>{};
  late final Stream<List<AppUser>> _friends;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _friends = context.read<UserService>().watchFriends(context.read<AuthProvider>().uid!);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_name.text.trim().isEmpty) return showSnack('Give your group a name.');
    if (_selected.isEmpty) return showSnack('Pick at least one friend.');
    setState(() => _busy = true);
    try {
      final id = await context.read<ChatService>().createGroup(
            me: context.read<AuthProvider>().uid!,
            name: _name.text,
            members: _selected.toList(),
          );
      if (!mounted) return;
      Navigator.pushReplacement(context, slideRoute(ChatScreen(chatId: id)));
    } catch (_) {
      showSnack('Could not create the group. Are you online?');
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New group', style: TextStyle(fontWeight: FontWeight.w800))),
      body: PastelBackground(
        child: ResponsiveCenter(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _name,
                  maxLength: 40,
                  decoration: const InputDecoration(
                      hintText: 'Group name', prefixIcon: Icon(Icons.groups_rounded), counterText: ''),
                ),
              ),
              Expanded(
                child: StreamBuilder<List<AppUser>>(
                  stream: _friends,
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return const ErrorRetry(message: 'Could not load friends.', onRetry: _noop);
                    }
                    if (!snap.hasData) return const LoadingView();
                    final list = snap.data!;
                    if (list.isEmpty) {
                      return const EmptyState(
                          icon: Icons.people_outline_rounded,
                          title: 'No friends yet',
                          subtitle: 'Add friends first, then build a group.');
                    }
                    return ListView(
                      children: [
                        for (final u in list)
                          CheckboxListTile(
                            value: _selected.contains(u.uid),
                            activeColor: AppColors.lavenderDark,
                            onChanged: (v) => setState(() => v == true ? _selected.add(u.uid) : _selected.remove(u.uid)),
                            secondary: UserAvatar(photoUrl: u.photoUrl, name: u.name),
                            title: Text(u.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                      ],
                    );
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _create,
                      child: Text('Create group (${_selected.length + 1})'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _noop() {}
