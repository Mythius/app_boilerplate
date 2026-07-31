import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import 'friends_tab.dart';
import 'hangout_tab.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final requestBadge = state.incomingRequests.length;

    final pages = [
      Scaffold(
        appBar: AppBar(
          title: const Text('Hangout'),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Settings',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
            ),
          ],
        ),
        body: const HangoutTab(),
      ),
      const FriendsTab(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.emoji_people_outlined), label: 'Hangout'),
          NavigationDestination(
            icon: requestBadge > 0
                ? Badge(label: Text('$requestBadge'), child: const Icon(Icons.people_outline))
                : const Icon(Icons.people_outline),
            label: 'Friends',
          ),
        ],
      ),
    );
  }
}
