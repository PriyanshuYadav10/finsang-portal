import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../widgets/common.dart';
import '../../widgets/nav.dart';
import '../notifications_screen.dart';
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
      ('Overview', Icons.dashboard_rounded, const StaffOverview()),
      if (canPeople) (st.isTeacher ? 'Students' : 'People', Icons.groups_rounded, const PeopleScreen()),
      if (canReview) ('Reviews', Icons.rate_review_rounded, const ReviewsScreen()),
      ('More', Icons.grid_view_rounded, const StaffMore()),
    ];
    if (tab >= tabs.length) tab = 0;
    final roleName = switch (st.role) { 'admin' => 'Admin', 'hr' => 'HR', _ => 'Teacher' };
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(children: [const Logo(size: 32), const SizedBox(width: 10), Text(tabs[tab].$1)]),
        actions: [const BellButton(), Padding(padding: const EdgeInsets.only(right: 14), child: Center(child: TagChip(roleName, kind: 'a')))],
      ),
      body: IndexedStack(index: tab, children: [for (final t in tabs) t.$3]),
      extendBody: true,
      bottomNavigationBar: FloatingNav(
        index: tab,
        onTap: (i) => setState(() => tab = i),
        items: [for (final t in tabs) NavItem(t.$2, t.$1)],
      ),
    );
  }
}
