import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_user.dart';
import '../services/user_service.dart';

/// Subscribes once to a user document and rebuilds when it changes.
class UserBuilder extends StatefulWidget {
  final String uid;
  final Widget Function(BuildContext context, AppUser? user) builder;
  const UserBuilder({super.key, required this.uid, required this.builder});

  @override
  State<UserBuilder> createState() => _UserBuilderState();
}

class _UserBuilderState extends State<UserBuilder> {
  late Stream<AppUser?> _stream;

  @override
  void initState() {
    super.initState();
    _stream = context.read<UserService>().watchUser(widget.uid);
  }

  @override
  void didUpdateWidget(covariant UserBuilder old) {
    super.didUpdateWidget(old);
    if (old.uid != widget.uid) {
      _stream = context.read<UserService>().watchUser(widget.uid);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<AppUser?>(
        stream: _stream,
        builder: (c, snap) => widget.builder(c, snap.data),
      );
}
