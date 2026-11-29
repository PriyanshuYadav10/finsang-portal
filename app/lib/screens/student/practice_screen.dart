import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/files.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'quiz_screen.dart';

class PracticeScreen extends StatelessWidget {
  const PracticeScreen({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Column(children: [
          Container(
            color: Colors.white,
            child: const TabBar(
              labelColor: C.ink,
              indicatorColor: C.gold,
              unselectedLabelColor: C.muted,
              labelStyle: TextStyle(fontWeight: FontWeight.w800),
              tabs: [Tab(text: 'QUIZZES'), Tab(text: 'ASSIGNMENTS')],
            ),
          ),
          const Expanded(child: TabBarView(children: [_Quizzes(), _Assignments()])),
        ]),
      );
}

class _Quizzes extends StatelessWidget {
  const _Quizzes();
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final me = st.studentRec();
    if (me == null) return const Empty('No enrollment found.');
    final pid = s(me['program']);
    final qs = st.questionsOf(pid);
    final topics = <String, List<J>>{};
    for (final q in qs) {
      topics.putIfAbsent(s(q['topic']), () => []).add(q);
    }
    final papers = st.papersOf(pid);
    final results = st.col('results').where((r) => r['email'] == me['email']).toList().reversed.toList();

    void start(String title, String mode, List<J> list, {int? mins, int? count}) {
      var l = [...list]..shuffle(Random());
      if (count != null && count > 0 && count < l.length) l = l.take(count).toList();
      pushPage(context, QuizScreen(title: title, mode: mode, questions: l, minutes: mins));
    }

    return Body(onRefresh: st.bootstrap, children: [
      const Heading('Practice by topic', sub: 'Quick quizzes that save your score'),
      if (topics.isEmpty) const Empty('No questions have been added yet.'),
      for (final e in topics.entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: FCard(
            pad: 14,
            onTap: () => start('Topic quiz: ${e.key}', 'Practice', e.value),
            child: Row(children: [
              const Icon(Icons.quiz_outlined, color: C.goldDark),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.key, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${e.value.length} ${e.value.length == 1 ? 'question' : 'questions'}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
              ])),
              const Icon(Icons.chevron_right),
            ]),
          ),
        ),
      if (qs.isNotEmpty && papers.isEmpty) ...[
        const Heading('Mock test'),
        FCard(pad: 14, onTap: () => start('Full mock test', 'Mock', qs, mins: max(5, qs.length)), child: Row(children: [const Icon(Icons.timer_outlined, color: C.goldDark), const SizedBox(width: 12), Expanded(child: Text('Full mock test · ${qs.length} questions', style: const TextStyle(fontWeight: FontWeight.w700))), const Icon(Icons.chevron_right)])),
      ],
      if (papers.isNotEmpty) ...[
        const Heading('Sample papers & assessments', sub: 'Timed, like the real thing'),
        for (final p in papers)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FCard(
              pad: 14,
              onTap: () => start(s(p['title']), s(p['type']).isEmpty ? 'Mock' : s(p['type']), qs, mins: n(p['mins'], 30), count: n(p['q'], 10)),
              child: Row(children: [
                const Icon(Icons.timer_outlined, color: C.goldDark),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s(p['title']), style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('${s(p['type'])} · ${p['q']} questions · ${p['mins']} min', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                ])),
                const Icon(Icons.chevron_right),
              ]),
            ),
          ),
      ],
      Heading('My results', sub: '${results.length} attempts'),
      if (results.isEmpty) const Empty('Your quiz scores will appear here.'),
      for (final r in results.take(10))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: FCard(
            pad: 12,
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s(r['title']), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${fmtDate(s(r['date']))} · ${s(r['mode'])}', style: const TextStyle(color: C.muted, fontSize: 12)),
              ])),
              TagChip('${r['score']}/${r['total']}', kind: n(r['score']) / max(1, n(r['total'], 1)) >= .6 ? 'g' : 'a'),
            ]),
          ),
        ),
    ]);
  }
}

class _Assignments extends StatefulWidget {
  const _Assignments();
  @override
  State<_Assignments> createState() => _AssignmentsState();
}

class _AssignmentsState extends State<_Assignments> {
  String filter = 'All';
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final me = st.studentRec();
    if (me == null) return const Empty('No enrollment found.');
    final all = st.assignmentsOf(s(me['program']));
    final list = all.where((a) => filter == 'All' || st.assignmentStatus(a) == filter).toList();
    return Body(onRefresh: st.bootstrap, children: [
      SizedBox(
        height: 38,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final f in ['All', 'Pending', 'Submitted', 'Evaluated', 'Overdue'])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(f),
                selected: filter == f,
                onSelected: (_) => setState(() => filter = f),
                selectedColor: C.gold,
                labelStyle: TextStyle(fontWeight: FontWeight.w700, color: filter == f ? C.ink : C.muted),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
        ]),
      ),
      const Gap(12),
      if (list.isEmpty) const Empty('No assignments in this view.'),
      for (final a in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FCard(
            accent: true,
            onTap: () => pushPage(context, AssignmentScreen(assignment: a)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(s(a['title']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5))),
                TagChip(st.assignmentStatus(a), kind: switch (st.assignmentStatus(a)) { 'Evaluated' => 'g', 'Submitted' => 't', 'Overdue' => 'r', _ => 'a' }),
              ]),
              const Gap(6),
              Text(s(a['desc']), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 13, height: 1.4)),
              const Gap(8),
              Wrap(spacing: 8, children: [TagChip('Due ${fmtDate(s(a['due']))}'), TagChip('${a['marks']} marks', kind: 'a')]),
            ]),
          ),
        ),
    ]);
  }
}

class AssignmentScreen extends StatefulWidget {
  const AssignmentScreen({super.key, required this.assignment});
  final J assignment;
  @override
  State<AssignmentScreen> createState() => _AssignmentScreenState();
}

class _AssignmentScreenState extends State<AssignmentScreen> {
  final link = TextEditingController(), note = TextEditingController();
  PlatformFile? file;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final old = context.read<AppStore>().submissionFor(s(widget.assignment['id']));
    if (old != null) {
      link.text = s(old['link']);
      note.text = s(old['note']) == '—' ? '' : s(old['note']);
    }
  }

  Future<void> _pick() async {
    final r = await FilePicker.platform.pickFiles(withData: true, type: FileType.custom, allowedExtensions: ['pdf', 'doc', 'docx', 'zip', 'txt', 'png', 'jpg', 'jpeg', 'ppt', 'pptx', 'xls', 'xlsx']);
    if (r != null && r.files.isNotEmpty) setState(() => file = r.files.first);
  }

  Future<void> _submit() async {
    final st = context.read<AppStore>();
    setState(() => busy = true);
    try {
      await st.submitAssignment(widget.assignment, link: link.text, note: note.text, bytes: file?.bytes, fileName: file?.name);
      if (mounted) {
        toast(context, 'Submitted ✓');
        Navigator.of(context).pop();
      }
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final a = widget.assignment;
    final sub = st.submissionFor(s(a['id']));
    final evaluated = sub != null && sub['status'] == 'Evaluated';
    return Scaffold(
      appBar: AppBar(title: const Text('Assignment')),
      body: Body(children: [
        Text(s(a['title']), style: Theme.of(context).textTheme.headlineSmall),
        const Gap(8),
        Wrap(spacing: 8, children: [TagChip('Due ${fmtDate(s(a['due']))}'), TagChip('${a['marks']} marks', kind: 'a'), TagChip(st.assignmentStatus(a), kind: evaluated ? 'g' : 'a')]),
        const Gap(12),
        Text(s(a['desc']), style: const TextStyle(height: 1.55)),
        if (s(a['fileId']).isNotEmpty) ...[
          const Gap(8),
          TextButton.icon(onPressed: () => openPortalFile(context, st, s(a['fileId']), 'assignment-brief'), icon: const Icon(Icons.attach_file), label: const Text('Download the brief')),
        ],
        if (evaluated) ...[
          const Gap(14),
          FCard(
            accent: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Scored ${sub['marks']}/${a['marks']}', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: C.green)),
              if (s(sub['feedback']).isNotEmpty) ...[const Gap(6), Text('Mentor feedback: ${s(sub['feedback'])}', style: const TextStyle(height: 1.5))],
            ]),
          ),
        ] else ...[
          const Heading('Your submission'),
          TextField(controller: link, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Link (GitHub, Drive, Figma…)')),
          const Gap(12),
          OutlinedButton.icon(
            onPressed: _pick,
            icon: const Icon(Icons.upload_file),
            label: Text(file?.name ?? (s(sub?['file']).isNotEmpty ? 'Uploaded: ${s(sub!['file'])} (tap to replace)' : 'Upload a file (optional)'), overflow: TextOverflow.ellipsis),
          ),
          const Gap(12),
          TextField(controller: note, maxLines: 3, decoration: const InputDecoration(labelText: 'Note to your mentor (optional)', alignLabelWithHint: true)),
          const Gap(14),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : _submit, child: Text(busy ? 'SUBMITTING…' : sub != null ? 'RESUBMIT' : 'SUBMIT'))),
        ],
      ]),
    );
  }
}
