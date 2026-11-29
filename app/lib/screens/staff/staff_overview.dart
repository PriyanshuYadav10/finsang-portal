import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/checkin_card.dart';
import '../../widgets/common.dart';
import '../student/student_home.dart' show greeting;

class StaffOverview extends StatelessWidget {
  const StaffOverview({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final pending = st.col('applications').where((a) => ['Pending', 'Under Review'].contains(a['status'])).length;
    final unread = st.col('messages').where((m) => m['read'] != true).length;
    final toReview = st.col('submissions').where((x) => x['status'] == 'Submitted').length;
    final today = st.istDay();
    final inToday = st.col('checkins').where((c) => c['date'] == today).length;
    final students = st.col('students');
    final avg = students.isEmpty ? 0 : (students.map(st.progressOf).reduce((a, b) => a + b) / students.length).round();
    final name = s(st.me?['name']).split(' ').first;
    return Body(onRefresh: st.bootstrap, children: [
      FCard(
        dark: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(greeting().toUpperCase(), style: const TextStyle(color: C.gold, fontWeight: FontWeight.w800, fontSize: 11.5, letterSpacing: 2)),
          const Gap(6),
          Text('$name 👋', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white)),
          Text(st.isTeacher ? 'Here is what needs you today.' : 'Here is what is happening at Finsang.', style: const TextStyle(color: Color(0xFFBDBAB0))),
        ]),
      ),
      const Gap(14),
      const CheckinCard(),
      const Gap(14),
      GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.7,
        children: [
          StatTile('${students.length}', st.isTeacher ? 'My students' : 'Students', icon: Icons.groups_outlined),
          if (st.can('students') && !st.isTeacher) StatTile('$pending', 'Applications waiting', icon: Icons.inbox_outlined),
          if (st.can('assessments') || st.can('assignments')) StatTile('$toReview', 'To review', icon: Icons.rate_review_outlined),
          if (st.can('inbox')) StatTile('$unread', 'Unread messages', icon: Icons.mail_outline),
          if (st.can('attendance')) StatTile('$inToday', 'Checked in today', icon: Icons.place_outlined),
          StatTile('$avg%', 'Average progress', icon: Icons.insights),
        ],
      ),
    ]);
  }
}
