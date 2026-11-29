import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../widgets/common.dart';
import 'people_screen.dart';
import 'reviews_screen.dart';
import 'staff_more.dart';
import 'staff_overview.dart';

/// The app for admins, HR and teachers. The tabs follow the access the admin gave this account.
class StaffShell extends StatefulWidget {
  const StaffShell({super.key});
  @override
  State<StaffShell> createState() => _StaffShellState();
}

class _StaffShellState extends State<StaffShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final canPeople = st.can('students');
    final canReview = st.can('assessments') || st.can('assignments');
    final tabs = <(String, IconData, Widget)>[
      ('Overview', Icons.dashboard_outlined, const StaffOverview()),
      if (canPeople) (st.isTeacher ? 'Students' : 'People', Icons.groups_outlined, const PeopleScreen()),
      if (canReview) ('Reviews', Icons.rate_review_outlined, const ReviewsScreen()),
      ('More', Icons.menu, const StaffMore()),
    ];
    if (tab >= tabs.length) tab = 0;
    final roleName = switch (st.role) { 'admin' => 'Admin', 'hr' => 'HR', _ => 'Teacher' };
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(children: [const Logo(size: 32), const SizedBox(width: 10), Text(tabs[tab].$1)]),
        actions: [Padding(padding: const EdgeInsets.only(right: 14), child: Center(child: TagChip(roleName, kind: 'a')))],
      ),
      body: IndexedStack(index: tab, children: [for (final t in tabs) t.$3]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [for (final t in tabs) NavigationDestination(icon: Icon(t.$2), label: t.$1)],
      ),
    );
  }
}
