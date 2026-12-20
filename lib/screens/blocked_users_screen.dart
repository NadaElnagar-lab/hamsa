import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/blocked_user.dart';
import '../providers/auth_provider.dart';
import '../services/block_service.dart';
import '../widgets/avatar.dart';
import '../widgets/pastel_background.dart';
import '../widgets/responsive.dart';
import '../widgets/state_views.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});
  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  late Stream<List<BlockedUser>> _stream;
  late final String _me;

  @override
  void initState() {
    super.initState();
    _me = context.read<AuthProvider>().uid!;
    _stream = context.read<BlockService>().watchBlocked(_me);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Blocked users', style: TextStyle(fontWeight: FontWeight.w800))),
      body: PastelBackground(
        child: ResponsiveCenter(
          child: StreamBuilder<List<BlockedUser>>(
            stream: _stream,
            builder: (context, snap) {
              if (snap.hasError) {
                return ErrorRetry(
                  message: 'Could not load the list.',
                  onRetry: () => setState(() => _stream = context.read<BlockService>().watchBlocked(_me)),
                );
              }
              if (!snap.hasData) return const LoadingView();
              final list = snap.data!;
              if (list.isEmpty) {
                return const EmptyState(
                  icon: Icons.shield_outlined,
                  title: 'No blocked users',
                  subtitle: 'People you block will appear here.',
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final b = list[i];
                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: AppColors.lavender.withAlpha(30), blurRadius: 10, offset: const Offset(0, 3))],
                    ),
                    child: ListTile(
                      leading: UserAvatar(photoUrl: b.photoUrl, name: b.name),
                      title: Text(b.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('ID: ${b.userCode}', style: const TextStyle(color: AppColors.textSoft)),
                      trailing: OutlinedButton(
                        onPressed: () async {
                          try {
                            await context.read<BlockService>().unblock(_me, b.uid);
                            showSnack('${b.name} is unblocked');
                          } catch (_) {
                            showSnack("Couldn't unblock right now.");
                          }
                        },
                        child: const Text('Unblock'),
                      ),
                    ),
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
