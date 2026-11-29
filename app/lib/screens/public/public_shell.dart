import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../auth/login_screen.dart';
import 'apply_screen.dart';
import 'home_screen.dart';
import 'more_screen.dart';
import 'programs_screen.dart';

/// What visitors see before logging in: home, programs, apply and more.
class PublicShell extends StatefulWidget {
  const PublicShell({super.key});
  @override
  State<PublicShell> createState() => _PublicShellState();
}

class _PublicShellState extends State<PublicShell> {
  int tab = 0;

  void go(int i) => setState(() => tab = i);

  @override
  Widget build(BuildContext context) {
    final pages = [HomeScreen(onTab: go), const ProgramsScreen(), const ApplyScreen(), const MoreScreen()];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(children: [const Logo(size: 34), const SizedBox(width: 10), const Text('Finsang 360°')]),
        actions: [
          TextButton(onPressed: () => pushPage(context, const LoginScreen()), child: const Text('LOG IN', style: TextStyle(color: C.goldBright, fontWeight: FontWeight.w800, letterSpacing: .8))),
          const SizedBox(width: 6),
        ],
      ),
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: go,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.school_outlined), selectedIcon: Icon(Icons.school), label: 'Programs'),
          NavigationDestination(icon: Icon(Icons.edit_note_outlined), selectedIcon: Icon(Icons.edit_note), label: 'Apply'),
          NavigationDestination(icon: Icon(Icons.menu), label: 'More'),
        ],
      ),
    );
  }
}
