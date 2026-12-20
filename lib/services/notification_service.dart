import 'package:firebase_messaging/firebase_messaging.dart';
import '../core/app_keys.dart';
import '../core/routes.dart';
import '../core/utils.dart';
import '../screens/chat_screen.dart';
import 'user_service.dart';

/// Registers the device for FCM and handles taps on notifications.
/// The pushes themselves are sent by Cloud Functions (functions/index.js).
class NotificationService {
  bool _started = false;

  Future<void> init(String uid, UserService users) async {
    if (_started) return;
    _started = true;
    final fm = FirebaseMessaging.instance;
    try {
      await fm.requestPermission();
      final token = await fm.getToken();
      if (token != null) await users.saveFcmToken(uid, token);
      fm.onTokenRefresh.listen((t) => users.saveFcmToken(uid, t));
    } catch (_) {
      // push is optional - the app still works without it
    }

    FirebaseMessaging.onMessage.listen((m) {
      final n = m.notification;
      if (n != null) showSnack('${n.title ?? ''}: ${n.body ?? ''}');
    });
    FirebaseMessaging.onMessageOpenedApp.listen(_open);
    final initial = await fm.getInitialMessage();
    if (initial != null) _open(initial);
  }

  void reset() => _started = false;

  void _open(RemoteMessage m) {
    final chatId = m.data['chatId'];
    if (chatId is String && chatId.isNotEmpty) {
      navigatorKey.currentState?.push(slideRoute(ChatScreen(chatId: chatId)));
    }
  }
}
