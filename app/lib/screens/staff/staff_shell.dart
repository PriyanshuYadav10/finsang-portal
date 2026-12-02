import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../widgets/common.dart';
import '../../widgets/nav.dart';
import '../../widgets/top_bar.dart';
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
      if (canPeople)
        (
          st.isTeacher ? 'Students' : 'People',
          Icons.groups_rounded,
          const PeopleScreen()
        ),
      if (canReview)
        ('Reviews', Icons.rate_review_rounded, const ReviewsScreen()),
      ('More', Icons.grid_view_rounded, const StaffMore()),
    ];
    if (tab >= tabs.length) tab = 0;
    return Scaffold(
      appBar: const TopBar(),
      body: IndexedStack(index: tab, children: [
        for (var i = 0; i < tabs.length; i++)
          TabPage(active: tab == i, child: tabs[i].$3)
      ]),
      bottomNavigationBar: FloatingNav(
        index: tab,
        onTap: (i) => setState(() => tab = i),
        items: [for (final t in tabs) NavItem(t.$2, t.$1)],
      ),
    );
  }
}
