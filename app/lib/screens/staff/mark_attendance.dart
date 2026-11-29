import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

extension AttendanceApi on AppStore {
  /// Programs the signed-in staff member may mark attendance for.
  List<J> attendancePrograms() {
    if (!isTeacher) return programs;
    final mine = (me?['programs'] as List? ?? const []).map((e) => s(e)).toSet();
    return programs.where((p) => mine.contains(s(p['id']))).toList();
  }

  List<J> studentsOfProgram(String pid) => col('students').where((x) => x['program'] == pid).toList();

  /// Saves one session like the website: a log record plus +1% for present and -3% for absent (kept within 0..100).
  /// Returns the saved log record.
  Future<J> markAttendance(String pid, String date, Set<String> present) async {
    final students = studentsOfProgram(pid);
    if (students.isEmpty) throw ApiException('There are no students in this program.');
    final rec = <String, dynamic>{
      'id': uid('AT'),
      'pid': pid,
      'date': date,
      'present': students.map((x) => s(x['email'])).where(present.contains).toList(),
      'absent': students.map((x) => s(x['email'])).where((e) => !present.contains(e)).toList(),
    };
    final updated = [
      for (final x in students) {...x, 'attendance': (n(x['attendance']) + (present.contains(s(x['email'])) ? 1 : -3)).clamp(0, 100)}
    ];
    await syncChanges({
      'attendanceLog': {'upsert': [rec], 'del': <String>[]},
      'students': {'upsert': updated, 'del': <String>[]},
    });
    await bootstrap();
    return rec;
  }
}

class MarkAttendanceScreen extends StatefulWidget {
  const MarkAttendanceScreen({super.key});
  @override
  State<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends State<MarkAttendanceScreen> {
  String? pid;
  String? date;
  Set<String>? present; // null until chosen: everyone present by default
  bool busy = false;

  String _iso(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _save(AppStore st, String p, List<J> students) async {
    setState(() => busy = true);
    try {
      final d = date ?? todayIso();
      final r = await st.markAttendance(p, d, present ?? students.map((x) => s(x['email'])).toSet());
      if (!mounted) return;
      setState(() => present = null);
      toast(context, 'Attendance saved · ${(r['present'] as List).length} present, ${(r['absent'] as List).length} absent');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final progs = st.attendancePrograms();
    if (progs.isEmpty) {
      return Scaffold(appBar: AppBar(title: const Text('Mark attendance')), body: const Empty('No programs available.', icon: Icons.fact_check_outlined));
    }
    final p = progs.any((x) => x['id'] == pid) ? pid! : s(progs.first['id']);
    final students = st.studentsOfProgram(p);
    final emails = students.map((x) => s(x['email'])).toSet();
    final on = (present ?? emails).intersection(emails);
    final d = date ?? todayIso();
    final log = st.col('attendanceLog').where((l) => l['pid'] == p).toList()..sort((a, b) => s(b['date']).compareTo(s(a['date'])));
    return Scaffold(
      appBar: AppBar(title: const Text('Mark attendance')),
      body: Body(onRefresh: st.bootstrap, children: [
        FCard(
          child: Column(children: [
            DropdownButtonFormField<String>(isExpanded: true, 
              initialValue: p,
              
              decoration: const InputDecoration(labelText: 'Program'),
              items: [for (final x in progs) DropdownMenuItem(value: s(x['id']), child: Text(s(x['name']), overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() {
                pid = v;
                present = null;
              }),
            ),
            const Gap(12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today, size: 18),
                label: Text(fmtDate(d)),
                onPressed: () async {
                  final x = await showDatePicker(context: context, initialDate: DateTime.parse(d), firstDate: DateTime(2024), lastDate: DateTime.now().add(const Duration(days: 1)));
                  if (x != null) setState(() => date = _iso(x));
                },
              ),
            ),
          ]),
        ),
        const Gap(14),
        Row(children: [
          Expanded(child: Text('${on.length} of ${students.length} present', style: const TextStyle(fontWeight: FontWeight.w800))),
          TextButton(onPressed: () => setState(() => present = Set.of(emails)), child: const Text('All present')),
          TextButton(onPressed: () => setState(() => present = <String>{}), child: const Text('None')),
        ]),
        if (students.isEmpty) const Empty('No students in this program.', icon: Icons.people_outline),
        for (final x in students)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FCard(
              pad: 4,
              child: CheckboxListTile(
                activeColor: C.goldDark,
                value: on.contains(s(x['email'])),
                onChanged: (v) => setState(() {
                  final cur = Set<String>.of(present ?? emails);
                  v == true ? cur.add(s(x['email'])) : cur.remove(s(x['email']));
                  present = cur;
                }),
                title: Text(s(x['name']), style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${s(x['email'])} · ${n(x['attendance'])}% attendance', style: const TextStyle(fontSize: 12.5)),
              ),
            ),
          ),
        const Gap(8),
        GoldButton(text: 'SAVE ATTENDANCE', icon: Icons.check, busy: busy, onTap: students.isEmpty || busy ? null : () => _save(st, p, students)),
        const Text('Ticked = present. Present adds 1% to a student\'s attendance, absent takes off 3%.', style: TextStyle(color: C.muted, fontSize: 12, height: 1.4)),
        const Heading('Recent sessions'),
        if (log.isEmpty) const Empty('No sessions logged yet.', icon: Icons.history),
        for (final l in log.take(8))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FCard(
              pad: 14,
              child: Row(children: [
                Expanded(child: Text(fmtDate(s(l['date'])), style: const TextStyle(fontWeight: FontWeight.w800))),
                TagChip('${(l['present'] as List? ?? const []).length} present', kind: 'g'),
                const SizedBox(width: 6),
                TagChip('${(l['absent'] as List? ?? const []).length} absent', kind: 'r'),
              ]),
            ),
          ),
      ]),
    );
  }
}
