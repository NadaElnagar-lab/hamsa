import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/utils.dart';
import '../models/app_user.dart';
import '../providers/auth_provider.dart';
import '../services/block_service.dart';

/// Asks for confirmation, then blocks [user]. Returns true if the block was sent.
Future<bool> confirmAndBlock(BuildContext context, AppUser user) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text('Block ${user.name}?'),
      content: const Text(
        "They won't be able to message you, call you, send friend requests or see your profile and posts. "
        'You will no longer be friends. You can unblock them any time from your profile.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD97A7A)),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Block'),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return false;
  final me = context.read<AuthProvider>().profile;
  if (me == null) return false;
  try {
    await context.read<BlockService>().block(me, user).timeout(const Duration(seconds: 10));
    showSnack('${user.name} is blocked');
    return true;
  } on TimeoutException {
    showSnack("You're offline — the block will apply when you reconnect.");
    return true;
  } catch (_) {
    showSnack("Couldn't block right now. Try again.");
    return false;
  }
}
