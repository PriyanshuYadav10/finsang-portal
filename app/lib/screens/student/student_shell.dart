import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../widgets/common.dart';
import '../../widgets/nav.dart';
import '../notifications_screen.dart';
import 'learn_screen.dart';
import 'practice_screen.dart';
import 'student_home.dart';
import 'student_more.dart';

class StudentShell extends StatefulWidget {
  const StudentShell({super.key});
  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int tab = 0;
  void go(int i) => setState(() => tab = i);

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final titles = ['Dashboard', 'Learn', 'Practice', 'More'];
    final pages = [StudentHome(onTab: go), const LearnScreen(), const PracticeScreen(), const StudentMore()];
    final pending = st.assignmentsOf(s(st.studentRec()?['program'])).where((a) => st.assignmentStatus(a) == 'Pending' || st.assignmentStatus(a) == 'Overdue').length;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(children: [const Logo(size: 32), const SizedBox(width: 10), Text(titles[tab])]),
        actions: const [BellButton(), SizedBox(width: 4)],
      ),
      body: IndexedStack(index: tab, children: pages),
      extendBody: true,
      bottomNavigationBar: FloatingNav(
        index: tab,
        onTap: go,
        items: [
          const NavItem(Icons.home_rounded, 'Home'),
          const NavItem(Icons.play_circle_rounded, 'Learn'),
          NavItem(Icons.edit_note_rounded, 'Practice', badge: pending),
          const NavItem(Icons.grid_view_rounded, 'More'),
        ],
      ),
    );
  }
}
