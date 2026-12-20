import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/notification_service.dart';
import '../services/user_service.dart';
import '../widgets/incoming_call_listener.dart';
import '../widgets/offline_banner.dart';
import 'chats_screen.dart';
import 'feed_screen.dart';
import 'friends_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  static const _items = [
    (Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'Chats'),
    (Icons.people_outline_rounded, Icons.people_rounded, 'Friends'),
    (Icons.auto_stories_outlined, Icons.auto_stories_rounded, 'Thoughts'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = context.read<AuthProvider>().uid;
      if (uid != null) {
        context.read<NotificationService>().init(uid, context.read<UserService>());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      ChatsScreen(onGoToFriends: () => setState(() => _index = 1)),
      const FriendsScreen(),
      const FeedScreen(),
      const ProfileScreen(),
    ];
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 840;
      final body = AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOut,
        child: KeyedSubtree(key: ValueKey(_index), child: pages[_index]),
      );
      return Scaffold(
        body: IncomingCallListener(
          child: Column(
            children: [
              SafeArea(bottom: false, child: const OfflineBanner()),
              Expanded(
                child: Row(
                  children: [
                    if (wide)
                      NavigationRail(
                        selectedIndex: _index,
                        onDestinationSelected: (i) => setState(() => _index = i),
                        backgroundColor: Colors.white,
                        labelType: NavigationRailLabelType.all,
                        destinations: [
                          for (final it in _items)
                            NavigationRailDestination(
                                icon: Icon(it.$1), selectedIcon: Icon(it.$2), label: Text(it.$3)),
                        ],
                      ),
                    Expanded(child: body),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                destinations: [
                  for (final it in _items)
                    NavigationDestination(icon: Icon(it.$1), selectedIcon: Icon(it.$2), label: it.$3),
                ],
              ),
      );
    });
  }
}
