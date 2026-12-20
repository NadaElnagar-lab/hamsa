import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

class ConnectivityProvider extends ChangeNotifier {
  ConnectivityProvider() {
    Connectivity().checkConnectivity().then(_update);
    _sub = Connectivity().onConnectivityChanged.listen(_update);
  }

  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool isOnline = true;

  void _update(List<ConnectivityResult> r) {
    final online = !r.every((e) => e == ConnectivityResult.none);
    if (online != isOnline) {
      isOnline = online;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
