import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../auth/login_screen.dart';
import '../../widgets/nav.dart';
import '../../widgets/top_bar.dart';
import 'apply_screen.dart';
import 'partners_screen.dart';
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
    final pages = [
      HomeScreen(onTab: go),
      const ProgramsScreen(),
      const PartnersScreen(embedded: true),
      const ApplyScreen(),
      const MoreScreen()
    ];
    return Scaffold(
      appBar: const TopBar(),
      body: IndexedStack(index: tab, children: [
        for (var i = 0; i < pages.length; i++)
          TabPage(active: tab == i, child: pages[i])
      ]),
      bottomNavigationBar: FloatingNav(
        index: tab,
        onTap: go,
        items: const [
          NavItem(Icons.home_rounded, 'Home'),
          NavItem(Icons.school_rounded, 'Courses'),
          NavItem(Icons.handshake_rounded, 'Partners'),
          NavItem(Icons.edit_note_rounded, 'Apply'),
          NavItem(Icons.grid_view_rounded, 'More')
        ],
      ),
    );
  }
}
