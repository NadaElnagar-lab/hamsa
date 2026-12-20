import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/app_keys.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/block_provider.dart';
import 'providers/connectivity_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'services/auth_service.dart';
import 'services/block_service.dart';
import 'services/call_service.dart';
import 'services/chat_service.dart';
import 'services/language_service.dart';
import 'services/notification_service.dart';
import 'services/ocr_service.dart';
import 'services/post_service.dart';
import 'services/smart_reply_service.dart';
import 'services/storage_service.dart';
import 'services/user_service.dart';

class HamsaApp extends StatelessWidget {
  const HamsaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // services (data layer)
        Provider<AuthService>(create: (_) => AuthService()),
        Provider<UserService>(create: (_) => UserService()),
        Provider<ChatService>(create: (_) => ChatService()),
        Provider<PostService>(create: (_) => PostService()),
        Provider<StorageService>(create: (_) => StorageService()),
        Provider<CallService>(create: (_) => CallService()),
        Provider<BlockService>(create: (_) => BlockService()),
        Provider<NotificationService>(create: (_) => NotificationService()),
        // on-device ML
        Provider<LanguageService>(create: (_) => LanguageService(), dispose: (_, s) => s.dispose()),
        Provider<SmartReplyService>(create: (_) => SmartReplyService(), dispose: (_, s) => s.dispose()),
        Provider<OcrService>(create: (_) => OcrService(), dispose: (_, s) => s.dispose()),
        // app state
        ChangeNotifierProvider(create: (_) => ConnectivityProvider()),
        ChangeNotifierProvider(
          create: (c) => AuthProvider(c.read<AuthService>(), c.read<UserService>(), c.read<NotificationService>()),
        ),
        ChangeNotifierProxyProvider<AuthProvider, BlockProvider>(
          create: (c) => BlockProvider(c.read<BlockService>()),
          update: (_, auth, block) => block!..setUser(auth.uid),
        ),
      ],
      child: MaterialApp(
        title: 'Hamsa',
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        scaffoldMessengerKey: messengerKey,
        theme: buildTheme(),
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    Widget child;
    if (auth.initializing) {
      child = const SplashScreen(key: ValueKey('splash'));
    } else if (auth.firebaseUser == null) {
      child = const AuthScreen(key: ValueKey('auth'));
    } else if (auth.profile == null) {
      child = const SplashScreen(key: ValueKey('setup'), message: 'Setting up your profile…');
    } else {
      child = HomeScreen(key: ValueKey(auth.uid));
    }
    return AnimatedSwitcher(duration: const Duration(milliseconds: 350), child: child);
  }
}
