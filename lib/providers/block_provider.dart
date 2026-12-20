import 'dart:async';
import '../core/view_state.dart';
import '../services/block_service.dart';

/// Keeps the set of users I blocked in memory so every screen can hide
/// their chats, posts and comments instantly.
class BlockProvider extends SafeNotifier {
  BlockProvider(this._service);
  final BlockService _service;

  StreamSubscription? _sub;
  String? _uid;
  Set<String> blockedIds = {};

  bool isBlocked(String uid) => blockedIds.contains(uid);

  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _sub?.cancel();
    blockedIds = {};
    if (uid == null) return;
    _sub = _service.watchBlocked(uid).listen((list) {
      blockedIds = list.map((b) => b.uid).toSet();
      notifyListeners();
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
