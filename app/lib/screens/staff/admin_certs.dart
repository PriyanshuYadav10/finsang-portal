import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

extension CertAdminOps on AppStore {
  /// Issues a certificate (POST /api/admin/certs). Returns the new certificate.
  Future<J> issueCertificate(String email, int score) async {
    final r = await adminCall('POST', '/api/admin/certs', {'email': email, 'score': score});
    return r['cert'] is Map ? Map<String, dynamic>.from(r['cert'] as Map) : <String, dynamic>{};
  }

  List<String> get certRequestEmails => (state['certReq'] as List? ?? const []).map((e) => s(e)).toList();
}

class AdminCertificatesScreen extends StatelessWidget {
  const AdminCertificatesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(children: [
          Container(
            color: Colors.white,
            child: TabBar(
              labelColor: C.ink,
              indicatorColor: C.gold,
              unselectedLabelColor: C.muted,
              labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
              tabs: [const Tab(text: 'ELIGIBLE'), Tab(text: 'REQUESTS (${st.certRequestEmails.length})'), Tab(text: 'ISSUED (${st.col('certs').length})')],
            ),
          ),
          const Expanded(child: TabBarView(children: [_Eligible(), _Requests(), _Issued()])),
        ]),
      ),
    );
  }
}

Future<void> _issue(BuildContext context, AppStore st, J student) async {
  final el = st.eligibility(student);
  if (!el.ok) {
    final go = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Not yet eligible'),
        content: Text('${s(student['name'])} has ${el.progress}% progress and ${el.score}% score, below the certificate criteria. Issue anyway?'),
        actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Issue anyway'))],
      ),
    );
    if (go != true) return;
  }
  try {
    final c = await st.issueCertificate(s(student['email']), el.score);
    if (context.mounted) toast(context, 'Certificate ${s(c['id'])} issued to ${s(student['name'])}.');
  } on ApiException catch (e) {
    if (context.mounted) toast(context, e.message, error: true);
  }
}

class _Eligible extends StatefulWidget {
  const _Eligible();
  @override
  State<_Eligible> createState() => _EligibleState();
}

class _EligibleState extends State<_Eligible> {
  String q = '';
  bool onlyEligible = false;
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final req = st.certRequestEmails;
    final list = st.col('students').where((x) {
      if (!'${x['name']} ${x['email']}'.toLowerCase().contains(q.toLowerCase())) return false;
      return !onlyEligible || st.eligibility(x).ok;
    }).toList();
    return Body(onRefresh: st.bootstrap, children: [
      TextField(onChanged: (v) => setState(() => q = v), decoration: const InputDecoration(hintText: 'Search students', prefixIcon: Icon(Icons.search))),
      const Gap(8),
      Row(children: [
        Text('Criteria: ${n(st.criteria['progress'], 80)}% progress, ${n(st.criteria['score'], 60)}% score', style: const TextStyle(color: C.muted, fontSize: 12.5)),
        const Spacer(),
        FilterChip(label: const Text('Eligible only'), selected: onlyEligible, onSelected: (v) => setState(() => onlyEligible = v), selectedColor: C.gold),
      ]),
      const Gap(8),
      if (list.isEmpty) const Empty('No students found.'),
      for (final x in list)
        Builder(builder: (_) {
          final el = st.eligibility(x), c = st.certOf(s(x['email']));
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FCard(
              pad: 14,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(s(x['name']), style: const TextStyle(fontWeight: FontWeight.w800))),
                  if (req.contains(s(x['email']))) const Padding(padding: EdgeInsets.only(right: 6), child: TagChip('Requested', kind: 'a')),
                  TagChip(el.ok ? 'Eligible' : 'Not yet', kind: el.ok ? 'g' : 'm'),
                ]),
                Text(st.pname(s(x['program'])), style: const TextStyle(color: C.muted, fontSize: 12.5)),
                const Gap(8),
                Text('Progress ${el.progress}% · Score ${el.score}% · Attendance ${n(x['attendance'], 100)}%', style: const TextStyle(fontSize: 13)),
                const Gap(6),
                ProgressBar(el.progress / 100, height: 6),
                const Gap(10),
                if (c != null)
                  TagChip('Certificate ${s(c['id'])}', kind: 'g')
                else
                  SizedBox(width: double.infinity, child: el.ok ? FilledButton(onPressed: () => _issue(context, st, x), child: const Text('ISSUE CERTIFICATE')) : OutlinedButton(onPressed: () => _issue(context, st, x), child: const Text('ISSUE ANYWAY'))),
              ]),
            ),
          );
        }),
    ]);
  }
}

class _Requests extends StatelessWidget {
  const _Requests();
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final pending = [for (final e in st.certRequestEmails) if (st.certOf(e) == null) e];
    return Body(onRefresh: st.bootstrap, children: [
      if (pending.isEmpty) const Empty('No pending certificate requests.', icon: Icons.workspace_premium_outlined),
      for (final e in pending)
        Builder(builder: (_) {
          final x = st.studentRec(e);
          if (x == null) return const SizedBox.shrink();
          final el = st.eligibility(x);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FCard(
              accent: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s(x['name']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                Text('${s(x['email'])} · ${st.pname(s(x['program']))}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                const Gap(8),
                Text('Progress ${el.progress}% · Score ${el.score}%'),
                const Gap(4),
                TagChip(el.ok ? 'Meets the criteria' : 'Below the criteria', kind: el.ok ? 'g' : 'a'),
                const Gap(12),
                SizedBox(width: double.infinity, child: FilledButton(onPressed: () => _issue(context, st, x), child: const Text('ISSUE CERTIFICATE'))),
              ]),
            ),
          );
        }),
    ]);
  }
}

class _Issued extends StatefulWidget {
  const _Issued();
  @override
  State<_Issued> createState() => _IssuedState();
}

class _IssuedState extends State<_Issued> {
  String q = '';
  void _details(AppStore st, J c) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.verified, color: C.green), const SizedBox(width: 8), Text('Valid certificate', style: Theme.of(context).textTheme.titleLarge)]),
          const Gap(12),
          for (final r in [['Certificate ID', s(c['id'])], ['Student', s(c['name'])], ['Email', s(c['email'])], ['Program', st.pname(s(c['pid']))], ['Issued', fmtDate(s(c['date']))], ['Score', '${n(c['score'])}%']])
            Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [SizedBox(width: 110, child: Text(r[0], style: const TextStyle(color: C.muted))), Expanded(child: Text(r[1], style: const TextStyle(fontWeight: FontWeight.w700)))])),
          const Gap(10),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final list = st.col('certs').reversed.where((c) => '${c['id']} ${c['name']} ${c['email']}'.toLowerCase().contains(q.toLowerCase())).toList();
    return Body(onRefresh: st.bootstrap, children: [
      TextField(onChanged: (v) => setState(() => q = v), decoration: const InputDecoration(hintText: 'Verify: search by certificate ID or name', prefixIcon: Icon(Icons.search))),
      const Gap(12),
      if (list.isEmpty) const Empty('No certificates found.'),
      for (final c in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FCard(
            pad: 14,
            onTap: () => _details(st, c),
            child: Row(children: [
              const IconTile(Icons.workspace_premium_outlined),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s(c['name']), style: const TextStyle(fontWeight: FontWeight.w800)),
                Text('${s(c['id'])} · ${st.pname(s(c['pid']))}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                Text('${fmtDate(s(c['date']))} · ${n(c['score'])}%', style: const TextStyle(color: C.muted, fontSize: 12.5)),
              ])),
              const Icon(Icons.chevron_right, color: C.muted),
            ]),
          ),
        ),
    ]);
  }
}
