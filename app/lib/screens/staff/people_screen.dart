import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'admin_students.dart';

class PeopleScreen extends StatelessWidget {
  const PeopleScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final showApps = !st.isTeacher;
    return DefaultTabController(
      length: showApps ? 2 : 1,
      child: Column(children: [
        if (showApps)
          Container(
            color: Colors.white,
            child: const TabBar(labelColor: C.ink, indicatorColor: C.gold, unselectedLabelColor: C.muted, labelStyle: TextStyle(fontWeight: FontWeight.w800), tabs: [Tab(text: 'APPLICATIONS'), Tab(text: 'STUDENTS')]),
          ),
        Expanded(child: TabBarView(children: [if (showApps) const _Applications(), const _Students()])),
      ]),
    );
  }
}

class _Applications extends StatefulWidget {
  const _Applications();
  @override
  State<_Applications> createState() => _ApplicationsState();
}

class _ApplicationsState extends State<_Applications> {
  String filter = 'Pending';

  Future<void> _approve(AppStore st, J a) async {
    try {
      await st.approveApplication(s(a['id']));
      if (mounted) toast(context, '${s(a['name'])} approved. The account is created and the welcome emails are queued.');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  Future<void> _reject(AppStore st, J a) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Reject ${s(a['name'])}?'),
        content: TextField(controller: c, decoration: const InputDecoration(labelText: 'Reason (shown to the applicant)')),
        actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Reject'))],
      ),
    );
    if (ok != true) return;
    try {
      await st.setApplicationStatus(a, 'Rejected', reason: c.text.trim());
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final all = st.col('applications').reversed.toList();
    final list = all.where((a) => filter == 'All' || (filter == 'Pending' ? ['Pending', 'Under Review'].contains(a['status']) : a['status'] == filter)).toList();
    return Body(onRefresh: st.bootstrap, children: [
      SizedBox(
        height: 38,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final f in ['Pending', 'Approved', 'Rejected', 'All'])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(label: Text(f), selected: filter == f, onSelected: (_) => setState(() => filter = f), selectedColor: C.gold, labelStyle: TextStyle(fontWeight: FontWeight.w700, color: filter == f ? C.ink : C.muted), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
            ),
        ]),
      ),
      const Gap(12),
      if (list.isEmpty) const Empty('No applications here.'),
      for (final a in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FCard(
            accent: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(s(a['name']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                TagChip(s(a['status']), kind: a['status'] == 'Approved' ? 'g' : a['status'] == 'Rejected' ? 'r' : 'a'),
              ]),
              Text('${s(a['id'])} · ${fmtDate(s(a['date']))}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
              const Gap(8),
              Text('${st.pname(s(a['program']))}', style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${s(a['qualification'])} · ${s(a['college'])} · ${s(a['city'])}', style: const TextStyle(color: C.muted, fontSize: 13)),
              const Gap(4),
              Row(children: [
                InkWell(onTap: () => launchUrl(Uri.parse('mailto:${a['email']}')), child: Text(s(a['email']), style: const TextStyle(color: C.goldDark, decoration: TextDecoration.underline))),
                const SizedBox(width: 12),
                InkWell(onTap: () => launchUrl(Uri.parse('tel:${s(a['phone']).replaceAll(RegExp(r'[^\d+]'), '')}')), child: Text(s(a['phone']), style: const TextStyle(color: C.goldDark, decoration: TextDecoration.underline))),
              ]),
              if (s(a['info']).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(s(a['info']), style: const TextStyle(fontSize: 13, height: 1.4))),
              if (!['Approved', 'Rejected'].contains(a['status'])) ...[
                const Gap(12),
                Row(children: [
                  Expanded(child: FilledButton(onPressed: () => _approve(st, a), child: const Text('APPROVE'))),
                  const SizedBox(width: 10),
                  Expanded(child: OutlinedButton(onPressed: () => _reject(st, a), child: const Text('REJECT'))),
                ]),
              ],
            ]),
          ),
        ),
    ]);
  }
}

class _Students extends StatefulWidget {
  const _Students();
  @override
  State<_Students> createState() => _StudentsState();
}

class _StudentsState extends State<_Students> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final list = st.col('students').where((x) => '${x['name']} ${x['email']} ${st.pname(s(x['program']))}'.toLowerCase().contains(q.toLowerCase())).toList();
    return Body(onRefresh: st.bootstrap, children: [
      TextField(onChanged: (v) => setState(() => q = v), decoration: const InputDecoration(hintText: 'Search name, email or program', prefixIcon: Icon(Icons.search))),
      const Gap(12),
      Text('${list.length} students', style: const TextStyle(color: C.muted)),
      const Gap(8),
      for (final x in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FCard(
            pad: 14,
            onTap: () => showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => _StudentSheet(student: x)),
            child: Row(children: [
              CircleAvatar(backgroundColor: C.ink, child: Text(s(x['name']).isEmpty ? '?' : s(x['name'])[0].toUpperCase(), style: const TextStyle(color: C.goldBright, fontWeight: FontWeight.w800))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s(x['name']), style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(st.pname(s(x['program'])), style: const TextStyle(color: C.muted, fontSize: 12.5)),
                const Gap(6),
                ProgressBar(st.progressOf(x) / 100, height: 6),
              ])),
              const SizedBox(width: 12),
              Text('${st.progressOf(x)}%', style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
          ),
        ),
    ]);
  }
}

class _StudentSheet extends StatelessWidget {
  const _StudentSheet({required this.student});
  final J student;
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final x = student, el = st.eligibility(x);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s(x['name']), style: Theme.of(context).textTheme.headlineSmall),
        Text(s(x['email']), style: const TextStyle(color: C.muted)),
        const Gap(10),
        Wrap(spacing: 8, runSpacing: 6, children: [
          TagChip(st.pname(s(x['program'])), kind: 'a'),
          TagChip(s(x['status']), kind: x['status'] == 'Active' ? 'g' : 'r'),
          TagChip('Fee: ${s(x['feeStatus'])}', kind: x['feeStatus'] == 'Paid' ? 'g' : 'a'),
          if (s(x['city']).isNotEmpty) TagChip(s(x['city'])),
        ]),
        const Gap(14),
        Text('Progress ${el.progress}% · Score ${el.score}%', style: const TextStyle(fontWeight: FontWeight.w700)),
        const Gap(6),
        ProgressBar(el.progress / 100),
        const Gap(8),
        Text(el.ok ? 'Eligible for the certificate' : 'Not yet eligible for the certificate', style: TextStyle(color: el.ok ? C.green : C.muted)),
        if (s(x['college']).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(s(x['college']), style: const TextStyle(color: C.muted))),
        const Gap(14),
        Row(children: [
          if (s(x['phone']).isNotEmpty) Expanded(child: OutlinedButton.icon(onPressed: () => launchUrl(Uri.parse('tel:${s(x['phone']).replaceAll(RegExp(r'[^\d+]'), '')}')), icon: const Icon(Icons.call), label: const Text('CALL'))),
          if (s(x['phone']).isNotEmpty) const SizedBox(width: 10),
          Expanded(child: OutlinedButton.icon(onPressed: () => launchUrl(Uri.parse('mailto:${x['email']}')), icon: const Icon(Icons.mail_outline), label: const Text('EMAIL'))),
        ]),
        if (!st.isTeacher && st.can('students')) ...[
          const Gap(10),
          GoldButton(text: 'MANAGE STUDENT', icon: Icons.tune_rounded, onTap: () {
            Navigator.pop(context);
            pushPage(context, StudentManageScreen(studentId: s(x['id'])));
          }),
        ],
        const Gap(10),
      ]),
    );
  }
}
