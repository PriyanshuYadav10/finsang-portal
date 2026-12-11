import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/checkin_card.dart';
import '../../widgets/common.dart';
import 'lesson_screen.dart';
import 'student_more.dart';

String greeting() {
  final h = DateTime.now().hour;
  return h < 5 ? 'Good night' : h < 12 ? 'Good morning' : h < 17 ? 'Good afternoon' : 'Good evening';
}

class StudentHome extends StatelessWidget {
  const StudentHome({super.key, required this.onTab});
  final void Function(int) onTab;

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final me = st.studentRec();
    final name = s(st.me?['name']).split(' ').first;
    if (me == null) {
      return Body(onRefresh: st.bootstrap, children: const [Empty('No enrollment found for this account. Please contact the admissions team.')]);
    }
    final pid = s(me['program']);
    final vids = st.videosOf(pid);
    final done = vids.where((v) => st.lessonDone(s(v['id']))).length;
    final next = vids.cast<J?>().firstWhere((v) => !st.lessonDone(s(v!['id'])) && !st.lessonLocked(pid, s(v['id'])), orElse: () => null);
    final prog = st.progressOf(me), score = st.scoreOf(me), el = st.eligibility(me);
    final as = st.assignmentsOf(pid);
    final todo = as.where((a) => ['Pending', 'Overdue'].contains(st.assignmentStatus(a))).toList()..sort((a, b) => s(a['due']).compareTo(s(b['due'])));
    final profile = st.profileInfo();
    final cert = st.certOf();
    final anns = st.col('announcements').where((a) => a['prog'] == 'all' || a['prog'] == pid).toList().reversed.take(3).toList();

    return Body(onRefresh: st.bootstrap, stagger: false, children: [
      if (!profile.complete)
        FCard(
          dark: true,
          pad: 14,
          onTap: () => pushPage(context, const ProfileScreen()),
          child: Row(children: [
            const Icon(Icons.person_outline, color: C.goldBright),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(profile.rejected > 0 ? 'Some documents need fixing' : 'Complete your profile · ${profile.percent}%', style: const TextStyle(color: C.goldBright, fontWeight: FontWeight.w800)),
              Text(profile.rejected > 0 ? 'Open My Profile to re-upload rejected documents.' : 'Still needed: ${profile.missing.join(', ')}', style: const TextStyle(color: Color(0xFFBDBAB0), fontSize: 12.5)),
            ])),
            const Icon(Icons.chevron_right, color: C.goldBright),
          ]),
        ),
      if (!profile.complete) const Gap(14),
      FadeIn(
        child: Row(children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(gradient: C.goldGrad, borderRadius: BorderRadius.circular(18)),
            child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: Theme.of(context).textTheme.titleLarge?.copyWith(color: C.ink)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(greeting().toUpperCase(), style: const TextStyle(color: C.goldDark, fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 1.8)),
              Text('$name 👋', style: Theme.of(context).textTheme.headlineSmall),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.auto_awesome_rounded, size: 15, color: C.goldBright),
              const SizedBox(width: 6),
              Text(levelOf(prog), style: const TextStyle(color: C.goldBright, fontWeight: FontWeight.w800, fontSize: 12.5)),
            ]),
          ),
        ]),
      ),
      const Gap(16),
      FadeIn(
        index: 1,
        child: FCard(
          dark: true,
          pad: 20,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('YOUR JOURNEY', style: TextStyle(color: C.gold, fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 1.8)),
                  const Gap(6),
                  Text(st.pname(pid), style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, height: 1.2)),
                  const Gap(8),
                  Text('$done of ${vids.length} lessons done', style: const TextStyle(color: Color(0xFFA9A79D), fontSize: 13)),
                  const Gap(2),
                  Text('${vids.length - done} to go', style: const TextStyle(color: Color(0xFFA9A79D), fontSize: 13)),
                ]),
              ),
              ProgressRing(value: prog / 100, size: 104, sub: 'complete'),
            ]),
            const Gap(16),
            if (next != null)
              GoldButton(text: 'CONTINUE: ${s(next['title'])}'.toUpperCase(), icon: Icons.play_arrow_rounded, onTap: () => pushPage(context, LessonScreen(pid: pid, lessonId: s(next['id']))))
            else if (vids.isNotEmpty)
              const Text('🎉 You have completed every lesson.', style: TextStyle(color: C.goldBright, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
      const Gap(14),
      const CheckinCard(),
      const Gap(14),
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: StatTile('$score%', 'Avg score', icon: Icons.insights)),
          const Gap(10),
          Expanded(child: StatTile('${todo.length}', 'To do', icon: Icons.assignment_outlined)),
          const Gap(10),
          Expanded(child: StatTile('${vids.length - done}', 'Lessons left', icon: Icons.play_lesson_outlined)),
        ]),
      ),
      const Heading('Certificate progress'),
      FCard(
        child: cert != null
            ? Row(children: [const Icon(Icons.workspace_premium, color: C.goldDark, size: 30), const SizedBox(width: 12), Expanded(child: Text('Certificate issued: ${s(cert['id'])}', style: const TextStyle(fontWeight: FontWeight.w800)))])
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _Req('Course completion', el.progress, n(st.criteria['progress'], 80), el.progressOk),
                const Gap(10),
                _Req('Assessment score', el.score, n(st.criteria['score'], 60), el.scoreOk),
                const Gap(10),
                Text(el.ok ? 'You are eligible. Request your certificate from More → Certificates.' : 'Meet both requirements to become eligible.', style: const TextStyle(color: C.muted, fontSize: 12.5)),
              ]),
      ),
      if (todo.isNotEmpty) ...[
        Heading('Up next', action: TextButton(onPressed: () => onTab(2), child: const Text('All tasks'))),
        for (final a in todo.take(3))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FCard(
              pad: 14,
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s(a['title']), style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('Due ${fmtDate(s(a['due']))} · ${a['marks']} marks', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                ])),
                TagChip(st.assignmentStatus(a), kind: st.assignmentStatus(a) == 'Overdue' ? 'r' : 'a'),
              ]),
            ),
          ),
      ],
      if (anns.isNotEmpty) ...[
        Heading('Announcements', action: TextButton(onPressed: () => pushPage(context, const AnnouncementsScreen()), child: const Text('See all'))),
        for (final a in anns)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FCard(
              pad: 14,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [TagChip(s(a['type']), kind: 'a'), const SizedBox(width: 8), Text(fmtDate(s(a['date'])), style: const TextStyle(color: C.muted, fontSize: 12))]),
                const Gap(6),
                Text(s(a['title']), style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
      ],
    ]);
  }
}

class _Req extends StatelessWidget {
  const _Req(this.label, this.value, this.need, this.ok);
  final String label;
  final int value, need;
  final bool ok;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('$value% / $need%', style: TextStyle(color: ok ? C.green : C.muted, fontWeight: FontWeight.w700)),
        ]),
        const Gap(6),
        ProgressBar((need == 0 ? 1 : value / need).toDouble(), height: 6),
      ]);
}
