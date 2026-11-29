import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../widgets/common.dart';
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
      ),
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: go,
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          const NavigationDestination(icon: Icon(Icons.play_circle_outline), selectedIcon: Icon(Icons.play_circle), label: 'Learn'),
          NavigationDestination(
              icon: Badge(isLabelVisible: pending > 0, label: Text('$pending'), child: const Icon(Icons.edit_note_outlined)),
              selectedIcon: const Icon(Icons.edit_note),
              label: 'Practice'),
          const NavigationDestination(icon: Icon(Icons.menu), label: 'More'),
        ],
      ),
    );
  }
}
