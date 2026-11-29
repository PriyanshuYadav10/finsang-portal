import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class ProgramReport {
  ProgramReport(this.id, this.name, this.icon, this.students, this.progress, this.score, this.attendance, this.certs);
  final String id, name, icon;
  final int students, progress, score, attendance, certs;
}

class ReportData {
  ReportData(this.programs, this.students, this.active, this.completed, this.certs, this.paid, this.appsByStatus, this.docsPending, this.checkinsToday, this.unread, this.messages, this.jobs, this.jobApps, this.jobAppsByStatus);
  final List<ProgramReport> programs;
  final int students, active, completed, certs, paid, docsPending, checkinsToday, unread, messages, jobs, jobApps;
  final Map<String, int> appsByStatus, jobAppsByStatus;
}

extension ReportsApi on AppStore {
  /// Pure local computation from the data the signed-in user may read.
  ReportData computeReport() {
    final sts = col('students'), certs = col('certs');
    int avg(Iterable<J> l, int Function(J) f) => l.isEmpty ? 0 : (l.fold<int>(0, (a, x) => a + f(x)) / l.length).round();
    final need = n(criteria['progress'], 80);
    final rows = [
      for (final p in programs)
        () {
          final l = sts.where((x) => x['program'] == p['id']).toList();
          return ProgramReport(s(p['id']), s(p['name']), s(p['icon']), l.length, avg(l, progressOf), avg(l, scoreOf), avg(l, (x) => n(x['attendance'])), certs.where((c) => c['pid'] == p['id']).length);
        }()
    ];
    Map<String, int> by(List<J> l, List<String> keys) => {for (final k in keys) k: l.where((x) => x['status'] == k).length};
    final today = istDay();
    return ReportData(
      rows,
      sts.length,
      sts.where((x) => x['status'] == 'Active').length,
      sts.where((x) => progressOf(x) >= need).length,
      certs.length,
      sts.where((x) => x['feeStatus'] == 'Paid').length,
      by(col('applications'), ['Pending', 'Under Review', 'Approved', 'Rejected']),
      col('documents').where((d) => d['status'] == 'Pending review').length,
      col('checkins').where((c) => c['date'] == today).length,
      col('messages').where((m) => m['read'] != true).length,
      col('messages').length,
      col('jobs').length,
      col('jobApps').length,
      by(col('jobApps'), ['Applied', 'Shortlisted', 'Interview Scheduled', 'Selected', 'Rejected']),
    );
  }
}

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final r = st.computeReport();
    final apps = r.appsByStatus.values.fold<int>(0, (a, b) => a + b);
    Widget grid(List<Widget> kids) => GridView.count(crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.45, children: kids);
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: Body(onRefresh: st.bootstrap, children: [
        const Text('Live from the portal data you can access.', style: TextStyle(color: C.muted, fontSize: 13)),
        const Gap(10),
        grid([
          StatTile('${r.students}', 'Students registered', icon: Icons.groups_outlined),
          StatTile('${r.active}', 'Active enrollments', icon: Icons.verified_outlined),
          StatTile('${r.completed}', 'Met completion goal', icon: Icons.flag_outlined),
          StatTile('${r.certs}', 'Certificates issued', icon: Icons.workspace_premium_outlined),
          StatTile('${r.paid} / ${r.students}', 'Fees marked paid', icon: Icons.payments_outlined),
          StatTile('$apps', 'Applications', icon: Icons.inbox_outlined),
          StatTile('${r.docsPending}', 'Documents to review', icon: Icons.description_outlined),
          StatTile('${r.checkinsToday}', 'Check-ins today', icon: Icons.place_outlined),
          StatTile('${r.unread}', 'Unread of ${r.messages} messages', icon: Icons.mail_outline),
          StatTile('${r.jobApps}', 'Job applications (${r.jobs} openings)', icon: Icons.work_outline),
        ]),
        const Heading('By program', sub: 'Students, average progress, score and attendance'),
        if (r.programs.isEmpty) const Empty('No programs yet.', icon: Icons.school_outlined),
        for (final p in r.programs)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FCard(
              pad: 14,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(p.icon.isEmpty ? '🎓' : p.icon, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                  TagChip('${p.students} students', kind: 'a'),
                ]),
                const Gap(12),
                _Metric('Average progress', p.progress),
                _Metric('Average score', p.score),
                _Metric('Average attendance', p.attendance),
                const Gap(4),
                Text('${p.certs} certificate${p.certs == 1 ? '' : 's'} issued', style: const TextStyle(color: C.muted, fontSize: 12.5)),
              ]),
            ),
          ),
        const Heading('Applications by status'),
        _Counts(r.appsByStatus),
        Heading('Placement', sub: '${r.jobs} openings · ${r.jobApps} applications'),
        _Counts(r.jobAppsByStatus),
      ]),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.v);
  final String label;
  final int v;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(label, style: const TextStyle(fontSize: 12.5, color: C.muted))), Text('$v%', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13))]),
          const Gap(4),
          ProgressBar(v / 100),
        ]),
      );
}

class _Counts extends StatelessWidget {
  const _Counts(this.m);
  final Map<String, int> m;
  @override
  Widget build(BuildContext context) => FCard(
        pad: 14,
        child: Column(children: [
          for (final e in m.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [Expanded(child: Text(e.key)), TagChip('${e.value}', kind: e.value > 0 ? 'a' : 'm')]),
            ),
        ]),
      );
}
