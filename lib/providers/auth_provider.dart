import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/user_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._auth, this._users, this._notifications) {
    _authSub = _auth.authChanges.listen(_onAuth);
  }

  final AuthService _auth;
  final UserService _users;
  final NotificationService _notifications;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<AppUser?>? _profileSub;

  User? firebaseUser;
  AppUser? profile;
  bool initializing = true;
  bool busy = false;

  String? get uid => firebaseUser?.uid;

  void _onAuth(User? u) {
    firebaseUser = u;
    _profileSub?.cancel();
    profile = null;
    if (u == null) {
      initializing = false;
      notifyListeners();
      return;
    }
    _profileSub = _users.watchUser(u.uid).listen((p) async {
      profile = p;
      initializing = false;
      notifyListeners();
      // Safety net: authenticated user without a profile document.
      if (p == null && !busy) {
        try {
          await _users.createProfile(
            uid: u.uid,
            name: u.displayName ?? (u.email ?? 'User').split('@').first,
            email: u.email ?? '',
          );
        } catch (_) {}
      }
    }, onError: (_) {
      initializing = false;
      notifyListeners();
    });
  }

  /// Returns null on success or an error message.
  Future<String?> signIn(String email, String password) async {
    busy = true;
    notifyListeners();
    try {
      await _auth.signIn(email, password);
      return null;
    } on FirebaseAuthException catch (e) {
      return AuthService.messageFor(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<String?> signUp(String name, String email, String password) async {
    busy = true;
    notifyListeners();
    try {
      final cred = await _auth.signUp(email, password);
      await cred.user!.updateDisplayName(name.trim());
      await _users.createProfile(uid: cred.user!.uid, name: name, email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return AuthService.messageFor(e);
    } catch (_) {
      return 'Could not finish creating your account. Check your connection.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<String?> resetPassword(String email) async {
    try {
      await _auth.sendPasswordReset(email);
      return null;
    } on FirebaseAuthException catch (e) {
      return AuthService.messageFor(e);
    }
  }

  Future<void> signOut() async {
    final id = uid;
    if (id != null) {
      try {
        final t = await FirebaseMessaging.instance.getToken();
        if (t != null) await _users.removeFcmToken(id, t);
      } catch (_) {}
    }
    _notifications.reset();
    await _auth.signOut();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
