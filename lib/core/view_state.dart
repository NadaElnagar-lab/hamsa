import 'package:flutter/foundation.dart';

enum ViewStatus { idle, loading, success, empty, error }

/// ChangeNotifier that ignores notifications after dispose
/// (async API calls can finish after the user left the screen).
class SafeNotifier extends ChangeNotifier {
  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
