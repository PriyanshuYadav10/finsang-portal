import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

const jobAppStatuses = ['Applied', 'Shortlisted', 'Interview Scheduled', 'Selected', 'Rejected'];

extension PlacementAdminOps on AppStore {
  /// Creates (no id) or updates a job. Returns the saved record. New openings also post a Placement announcement like the website.
  Future<J> saveJob(J form, {String? id}) async {
    final rec = {
      'id': id ?? uid('J'),
      'title': s(form['title']).trim(),
      'company': s(form['company']).trim(),
      'org': s(form['org']).isEmpty ? 'finsang' : s(form['org']),
      'type': form['type'] == 'Internship' ? 'Internship' : 'Job',
      'loc': s(form['loc']).trim(),
      'prog': s(form['prog']).isEmpty ? 'any' : s(form['prog']),
      'min': n(form['min'], 60).clamp(0, 100),
      'desc': s(form['desc']).trim(),
      'elig': asListOfStrings(form['elig']),
    };
    await saveRecord('jobs', rec);
    if (id == null) {
      try {
        await saveRecord('announcements', {
          'id': uid('N'), 'type': 'Placement', 'title': 'New opening: ${rec['title']}', 'body': '${rec['company']} · ${rec['type']}. Check eligibility in Placement.',
          'date': todayIso(), 'prog': rec['prog'] == 'any' ? 'all' : rec['prog'], 'by': 'admin'
        });
      } on ApiException {
        // the announcement is optional
      }
    }
    return rec;
  }

  Future<void> deleteJob(String id) => deleteRecord('jobs', id);

  Future<void> setJobApplicantStatus(J app, String status) => saveRecord('jobApps', {...app, 'status': status});

  Future<void> deleteJobApplicant(String id) => deleteRecord('jobApps', id);

  /// Schedules an interview for an applicant and moves them to 'Interview Scheduled'.
  Future<J> scheduleInterview(J app, {required String date, String time = '11:00 AM', String mode = 'Video call'}) async {
    final rec = {'id': uid('I'), 'email': s(app['email']), 'jobId': s(app['jobId']), 'date': date, 'time': time, 'mode': mode};
    await saveRecord('interviews', rec);
    await saveRecord('jobApps', {...app, 'status': 'Interview Scheduled'});
    return rec;
  }

  Future<void> cancelInterview(String id) => deleteRecord('interviews', id);

  Future<J> saveEmployer(J form, {String? id}) async {
    final rec = {'id': id ?? uid('E'), 'name': s(form['name']).trim(), 'contact': s(form['contact']).trim(), 'phone': s(form['phone']).trim(), 'notes': s(form['notes']).trim()};
    await saveRecord('employers', rec);
    return rec;
  }

  Future<void> deleteEmployer(String id) => deleteRecord('employers', id);
}

List<String> asListOfStrings(dynamic v) {
  if (v is String) return v.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  if (v is List) return v.map((e) => s(e).trim()).where((e) => e.isNotEmpty).toList();
  return [];
}

Future<bool> _confirm(BuildContext c, String title, String body, String action) async =>
    await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(d, true), child: Text(action, style: const TextStyle(color: C.red)))],
      ),
    ) ==
    true;

Future<void> _guard(BuildContext c, Future<void> Function() f, [String? ok]) async {
  try {
    await f();
    if (ok != null && c.mounted) toast(c, ok);
  } on ApiException catch (e) {
    if (c.mounted) toast(c, e.message, error: true);
  }
}

class AdminPlacementScreen extends StatelessWidget {
  const AdminPlacementScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(children: [
          Container(
            color: Colors.white,
            child: const TabBar(
              labelColor: C.ink,
              indicatorColor: C.gold,
              unselectedLabelColor: C.muted,
              labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
              tabs: [Tab(text: 'JOBS'), Tab(text: 'APPLICANTS'), Tab(text: 'INTERVIEWS'), Tab(text: 'EMPLOYERS')],
            ),
          ),
          const Expanded(child: TabBarView(children: [_Jobs(), _Applicants(), _Interviews(), _Employers()])),
        ]),
      ),
    );
  }
}

// ---------------- jobs ----------------
class _Jobs extends StatelessWidget {
  const _Jobs();
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final jobs = st.col('jobs');
    return Body(onRefresh: st.bootstrap, children: [
      Heading('Openings (${jobs.length})', sub: 'Placement assistance only, no guarantee of employment.', action: FilledButton.icon(onPressed: () => pushPage(context, const _JobForm()), icon: const Icon(Icons.add, size: 18), label: const Text('ADD'))),
      if (jobs.isEmpty) const Empty('No openings yet.', icon: Icons.work_outline),
      for (final j in jobs)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FCard(
            pad: 14,
            onTap: () => pushPage(context, _JobForm(job: j)),
            child: Row(children: [
              const IconTile(Icons.work_outline),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s(j['title']), style: const TextStyle(fontWeight: FontWeight.w800)),
                Text('${s(j['company'])} · ${s(j['loc'])}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                const Gap(6),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  TagChip(s(j['type']), kind: j['type'] == 'Job' ? 'g' : 'a'),
                  TagChip(j['prog'] == 'any' ? 'Any program' : st.pname(s(j['prog']))),
                  TagChip('Min ${n(j['min'])}%'),
                  TagChip('${st.col('jobApps').where((a) => a['jobId'] == j['id']).length} applicants', kind: 't'),
                ]),
              ])),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: C.red),
                onPressed: () async {
                  if (await _confirm(context, 'Remove this opening?', 'Applications for it will show as removed.', 'Remove') && context.mounted) {
                    await _guard(context, () => st.deleteJob(s(j['id'])), 'Opening removed.');
                  }
                },
              ),
            ]),
          ),
        ),
    ]);
  }
}

class _JobForm extends StatefulWidget {
  const _JobForm({this.job});
  final J? job;
  @override
  State<_JobForm> createState() => _JobFormState();
}

class _JobFormState extends State<_JobForm> {
  late final title = TextEditingController(text: s(widget.job?['title']));
  late final company = TextEditingController(text: s(widget.job?['company']));
  late final loc = TextEditingController(text: s(widget.job?['loc']));
  late final min = TextEditingController(text: '${widget.job == null ? 60 : n(widget.job!['min'])}');
  late final desc = TextEditingController(text: s(widget.job?['desc']));
  late final elig = TextEditingController(text: asListOfStrings(widget.job?['elig']).join('\n'));
  late String type = widget.job?['type'] == 'Internship' ? 'Internship' : 'Job';
  late String prog = s(widget.job?['prog']).isEmpty ? 'any' : s(widget.job!['prog']);
  bool busy = false;

  @override
  void dispose() {
    for (final c in [title, company, loc, min, desc, elig]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(AppStore st) async {
    if (title.text.trim().isEmpty || company.text.trim().isEmpty || loc.text.trim().isEmpty || desc.text.trim().isEmpty) {
      return toast(context, 'Title, company, location and description are required.', error: true);
    }
    setState(() => busy = true);
    try {
      await st.saveJob({
        'title': title.text, 'company': company.text, 'loc': loc.text, 'type': type, 'prog': prog, 'min': n(min.text, 60), 'desc': desc.text, 'elig': elig.text,
        'org': widget.job?['org'] ?? 'finsang',
      }, id: widget.job == null ? null : s(widget.job!['id']));
      if (!mounted) return;
      toast(context, 'Saved.');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final progs = st.programs;
    return Scaffold(
      appBar: AppBar(title: Text(widget.job == null ? 'Publish opening' : 'Edit opening')),
      body: Body(children: [
        FCard(
          child: Column(children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
            const Gap(12),
            Autocomplete<String>(
              initialValue: TextEditingValue(text: company.text),
              optionsBuilder: (v) => st.col('employers').map((e) => s(e['name'])).where((x) => x.toLowerCase().contains(v.text.toLowerCase())),
              onSelected: (v) => company.text = v,
              fieldViewBuilder: (c, ctl, fn, _) => TextField(controller: ctl, focusNode: fn, onChanged: (v) => company.text = v, decoration: const InputDecoration(labelText: 'Company')),
            ),
            const Gap(12),
            TextField(controller: loc, decoration: const InputDecoration(labelText: 'Location')),
            const Gap(12),
            DropdownButtonFormField<String>(isExpanded: true, 
              initialValue: type,
              decoration: const InputDecoration(labelText: 'Type'),
              items: const [DropdownMenuItem(value: 'Job', child: Text('Job')), DropdownMenuItem(value: 'Internship', child: Text('Internship'))],
              onChanged: (v) => setState(() => type = v ?? type),
            ),
            const Gap(12),
            DropdownButtonFormField<String>(isExpanded: true, 
              initialValue: prog == 'any' || progs.any((p) => p['id'] == prog) ? prog : 'any',
              
              decoration: const InputDecoration(labelText: 'Program'),
              items: [const DropdownMenuItem(value: 'any', child: Text('Any program')), for (final p in progs) DropdownMenuItem(value: s(p['id']), child: Text(s(p['name']), overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() => prog = v ?? 'any'),
            ),
            const Gap(12),
            TextField(controller: min, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Minimum readiness / avg score (%)')),
            const Gap(12),
            TextField(controller: desc, maxLines: 4, decoration: const InputDecoration(labelText: 'Description')),
            const Gap(12),
            TextField(controller: elig, maxLines: 4, decoration: const InputDecoration(labelText: 'Eligibility (one per line)')),
            const Gap(16),
            SizedBox(width: double.infinity, child: GoldButton(text: widget.job == null ? 'PUBLISH' : 'SAVE', busy: busy, onTap: () => _save(st))),
          ]),
        ),
      ]),
    );
  }
}

// ---------------- applicants ----------------
class _Applicants extends StatelessWidget {
  const _Applicants();

  Future<void> _schedule(BuildContext context, AppStore st, J a) async {
    final date = TextEditingController(text: todayIso()), time = TextEditingController(text: '11:00 AM');
    var mode = 'Video call';
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, set) => AlertDialog(
          title: const Text('Schedule interview'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: date, decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)')),
            const Gap(10),
            TextField(controller: time, decoration: const InputDecoration(labelText: 'Time')),
            const Gap(10),
            DropdownButtonFormField<String>(isExpanded: true, 
              initialValue: mode,
              decoration: const InputDecoration(labelText: 'Mode'),
              items: [for (final m in ['Video call', 'On-site', 'Phone']) DropdownMenuItem(value: m, child: Text(m))],
              onChanged: (v) => set(() => mode = v ?? mode),
            ),
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Schedule'))],
        ),
      ),
    );
    final dv = date.text.trim(), tv = time.text.trim();
    date.dispose();
    time.dispose();
    if (ok != true || !context.mounted) return;
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dv)) return toast(context, 'Use the date format YYYY-MM-DD.', error: true);
    await _guard(context, () => st.scheduleInterview(a, date: dv, time: tv, mode: mode), 'Interview scheduled.');
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final apps = st.col('jobApps').reversed.toList();
    return Body(onRefresh: st.bootstrap, children: [
      if (apps.isEmpty) const Empty('No applications yet.', icon: Icons.people_outline),
      for (final a in apps)
        Builder(builder: (_) {
          final job = st.col('jobs').firstWhere((j) => j['id'] == a['jobId'], orElse: () => <String, dynamic>{});
          final stu = st.studentRec(s(a['email']));
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FCard(
              pad: 14,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s(a['name']).isEmpty ? s(a['email']) : s(a['name']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                Text(s(a['email']), style: const TextStyle(color: C.muted, fontSize: 12.5)),
                const Gap(6),
                Text(job.isEmpty ? 'Opening removed' : '${s(job['title'])} · ${s(job['company'])}', style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('Applied ${fmtDate(s(a['date']))}${stu == null ? '' : ' · ${st.pname(s(stu['program']))} · avg score ${st.scoreOf(stu)}%'}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                const Gap(10),
                Row(children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(isExpanded: true, 
                      initialValue: jobAppStatuses.contains(a['status']) ? s(a['status']) : null,
                      isDense: true,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: [for (final x in jobAppStatuses) DropdownMenuItem(value: x, child: Text(x))],
                      onChanged: (v) {
                        if (v != null && v != a['status']) _guard(context, () => st.setJobApplicantStatus(a, v), 'Status updated.');
                      },
                    ),
                  ),
                  IconButton(tooltip: 'Schedule interview', icon: const Icon(Icons.event_available_outlined), onPressed: () => _schedule(context, st, a)),
                  IconButton(
                    tooltip: 'Remove',
                    icon: const Icon(Icons.delete_outline, color: C.red),
                    onPressed: () async {
                      if (await _confirm(context, 'Remove this application?', 'The student will no longer see it.', 'Remove') && context.mounted) {
                        await _guard(context, () => st.deleteJobApplicant(s(a['id'])), 'Application removed.');
                      }
                    },
                  ),
                ]),
              ]),
            ),
          );
        }),
    ]);
  }
}

// ---------------- interviews ----------------
class _Interviews extends StatelessWidget {
  const _Interviews();
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final list = st.col('interviews').toList()..sort((a, b) => s(a['date']).compareTo(s(b['date'])));
    return Body(onRefresh: st.bootstrap, children: [
      if (list.isEmpty) const Empty('No interviews scheduled. Schedule one from the Applicants tab.', icon: Icons.event_outlined),
      for (final i in list)
        Builder(builder: (_) {
          final job = st.col('jobs').firstWhere((j) => j['id'] == i['jobId'], orElse: () => <String, dynamic>{});
          final stu = st.studentRec(s(i['email']));
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FCard(
              pad: 14,
              child: Row(children: [
                const IconTile(Icons.event_outlined),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(stu == null ? s(i['email']) : s(stu['name']), style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text(job.isEmpty ? 'Opening removed' : '${s(job['title'])} · ${s(job['company'])}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                  Text('${fmtDate(s(i['date']))} · ${s(i['time'])} · ${s(i['mode'])}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                ])),
                TextButton(
                  onPressed: () async {
                    if (await _confirm(context, 'Cancel this interview?', 'The student will no longer see it.', 'Cancel interview') && context.mounted) {
                      await _guard(context, () => st.cancelInterview(s(i['id'])), 'Interview cancelled.');
                    }
                  },
                  child: const Text('CANCEL', style: TextStyle(color: C.red)),
                ),
              ]),
            ),
          );
        }),
    ]);
  }
}

// ---------------- employers ----------------
class _Employers extends StatelessWidget {
  const _Employers();

  Future<void> _edit(BuildContext context, AppStore st, [J? e]) async {
    final name = TextEditingController(text: s(e?['name'])), contact = TextEditingController(text: s(e?['contact']));
    final phone = TextEditingController(text: s(e?['phone'])), notes = TextEditingController(text: s(e?['notes']));
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(e == null ? 'Add employer' : 'Edit employer'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
            const Gap(10),
            TextField(controller: contact, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Contact email')),
            const Gap(10),
            TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone')),
            const Gap(10),
            TextField(controller: notes, maxLines: 3, decoration: const InputDecoration(labelText: 'Notes')),
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Save'))],
      ),
    );
    final form = {'name': name.text, 'contact': contact.text, 'phone': phone.text, 'notes': notes.text};
    for (final c in [name, contact, phone, notes]) {
      c.dispose();
    }
    if (ok != true || !context.mounted) return;
    if (s(form['name']).trim().isEmpty) return toast(context, 'Employer name is required.', error: true);
    await _guard(context, () => st.saveEmployer(form, id: e == null ? null : s(e['id'])), 'Saved.');
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final list = st.col('employers');
    return Body(onRefresh: st.bootstrap, children: [
      Heading('Employers (${list.length})', action: FilledButton.icon(onPressed: () => _edit(context, st), icon: const Icon(Icons.add, size: 18), label: const Text('ADD'))),
      if (list.isEmpty) const Empty('No employers yet.', icon: Icons.business_outlined),
      for (final e in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FCard(
            pad: 14,
            onTap: () => _edit(context, st, e),
            child: Row(children: [
              const IconTile(Icons.business_outlined),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s(e['name']), style: const TextStyle(fontWeight: FontWeight.w800)),
                Text('${st.col('jobs').where((j) => j['company'] == e['name']).length} open roles · ${s(e['contact']).isEmpty ? 'no contact' : s(e['contact'])}${s(e['phone']).isEmpty ? '' : ' · ${s(e['phone'])}'}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                if (s(e['notes']).isNotEmpty) Text(s(e['notes']), style: const TextStyle(fontSize: 12.5)),
              ])),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: C.red),
                onPressed: () async {
                  if (await _confirm(context, 'Delete this employer record?', s(e['name']), 'Delete') && context.mounted) {
                    await _guard(context, () => st.deleteEmployer(s(e['id'])), 'Employer deleted.');
                  }
                },
              ),
            ]),
          ),
        ),
    ]);
  }
}
