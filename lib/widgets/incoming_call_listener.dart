import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../models/call_invite.dart';
import '../providers/auth_provider.dart';
import '../screens/call_screen.dart';
import '../services/call_service.dart';
import 'avatar.dart';

/// Listens for calls that are ringing for the current user and shows an
/// accept / decline dialog. If the caller hangs up first, the dialog closes.
class IncomingCallListener extends StatefulWidget {
  final Widget child;
  const IncomingCallListener({super.key, required this.child});
  @override
  State<IncomingCallListener> createState() => _IncomingCallListenerState();
}

class _IncomingCallListenerState extends State<IncomingCallListener> {
  StreamSubscription<List<CallInvite>>? _sub;
  String? _activeId;
  BuildContext? _dialogCtx;

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthProvider>().uid;
    if (uid != null) {
      _sub = context.read<CallService>().watchIncoming(uid).listen(_onInvites, onError: (_) {});
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _onInvites(List<CallInvite> list) {
    final uid = context.read<AuthProvider>().uid;
    final fresh = list.where((c) {
      final age = DateTime.now().difference(c.createdAt ?? DateTime.now()).inSeconds;
      return c.callerId != uid && age < 45;
    }).toList();

    if (_activeId != null && !fresh.any((c) => c.id == _activeId)) {
      final ctx = _dialogCtx;
      if (ctx != null && ctx.mounted) Navigator.of(ctx).pop(null); // caller cancelled
      return;
    }
    if (_activeId == null && fresh.isNotEmpty) _show(fresh.first);
  }

  Future<void> _show(CallInvite c) async {
    _activeId = c.id;
    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        _dialogCtx = ctx;
        return _IncomingDialog(invite: c);
      },
    );
    _dialogCtx = null;
    if (!mounted) return;
    final me = context.read<AuthProvider>().profile;
    final service = context.read<CallService>();
    if (accepted == null || me == null) {
      _activeId = null;
      return;
    }
    await service.stopRinging(c.id, me.uid).catchError((_) {});
    if (accepted && mounted) {
      await Navigator.of(context).push(slideRoute(
          CallScreen(callId: c.id, isVideo: c.isVideo, isGroup: c.isGroup, me: me)));
    }
    _activeId = null;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _IncomingDialog extends StatelessWidget {
  final CallInvite invite;
  const _IncomingDialog({required this.invite});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            UserAvatar(name: invite.callerName, radius: 38),
            const SizedBox(height: 14),
            Text(invite.callerName,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              invite.isGroup
                  ? 'Group ${invite.isVideo ? 'video' : 'voice'} call · ${invite.chatName}'
                  : 'Incoming ${invite.isVideo ? 'video' : 'voice'} call…',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSoft),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _RoundBtn(color: const Color(0xFFF4A6A6), icon: Icons.call_end_rounded,
                    onTap: () => Navigator.pop(context, false)),
                _RoundBtn(color: const Color(0xFF8FD6B5),
                    icon: invite.isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                    onTap: () => Navigator.pop(context, true)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  final Color color;
  final IconData icon;
  final VoidCallback onTap;
  const _RoundBtn({required this.color, required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: color,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(18), child: Icon(icon, color: Colors.white, size: 28)),
        ),
      );
}
