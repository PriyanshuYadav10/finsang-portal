import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../widgets/common.dart';
import '../../widgets/nav.dart';
import '../../widgets/top_bar.dart';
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
    final pages = [
      StudentHome(onTab: go),
      const LearnScreen(),
      const PracticeScreen(),
      const PlacementScreen(embedded: true),
      const StudentMore()
    ];
    final pending = st
        .assignmentsOf(s(st.studentRec()?['program']))
        .where((a) =>
            st.assignmentStatus(a) == 'Pending' ||
            st.assignmentStatus(a) == 'Overdue')
        .length;
    return Scaffold(
      appBar: const TopBar(),
      body: IndexedStack(index: tab, children: [
        for (var i = 0; i < pages.length; i++)
          TabPage(active: tab == i, child: pages[i])
      ]),
      bottomNavigationBar: FloatingNav(
        index: tab,
        onTap: go,
        items: [
          const NavItem(Icons.home_rounded, 'Home'),
          const NavItem(Icons.play_circle_rounded, 'Learn'),
          NavItem(Icons.edit_note_rounded, 'Practice', badge: pending),
          const NavItem(Icons.work_rounded, 'Jobs'),
          const NavItem(Icons.grid_view_rounded, 'More'),
        ],
      ),
    );
  }
}
