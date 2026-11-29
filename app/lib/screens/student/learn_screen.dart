import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/files.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'lesson_screen.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final me = st.studentRec();
    if (me == null) return const Empty('No enrollment found for this account.');
    final pid = s(me['program']), p = st.program(pid);
    if (p == null) return const Empty('Your program is not available right now.');
    final mods = st.modulesOf(pid), states = st.moduleStates(pid);
    final total = mods.fold<int>(0, (a, m) => a + asList(m['videos']).length);
    final done = mods.fold<int>(0, (a, m) => a + asList(m['videos']).where((v) => st.lessonDone(s(v['id']))).length);

    return Body(onRefresh: st.bootstrap, children: [
      FadeIn(
        child: FCard(
          dark: true,
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${p['icon']} ${s(p['name'])}', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, height: 1.2)),
                const Gap(8),
                Text('$done of $total lessons', style: const TextStyle(color: Color(0xFFA9A79D), fontSize: 13)),
                const Gap(2),
                const Text('Modules unlock one after another', style: TextStyle(color: Color(0xFFA9A79D), fontSize: 12.5)),
                const Gap(10),
                OutlinedButton.icon(
                  onPressed: () => _switchTrack(context, st, pid),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: const Text('SWITCH TRACK'),
                  style: OutlinedButton.styleFrom(foregroundColor: C.goldBright, side: const BorderSide(color: C.gold), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9)),
                ),
              ]),
            ),
            ProgressRing(value: total == 0 ? 0 : done / total, size: 86, stroke: 8),
          ]),
        ),
      ),
      const Gap(12),
      if (mods.isEmpty) const Empty('No lessons have been added yet.'),
      for (var i = 0; i < mods.length; i++) _ModuleCard(pid: pid, index: i, module: mods[i], state: states[i]),
    ]);
  }
}

/// Your one fee unlocks every track: pick the one you are working on now.
Future<void> _switchTrack(BuildContext context, AppStore st, String current) => showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (c) => Container(
        decoration: const BoxDecoration(color: C.paper, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(4)))),
          const Gap(14),
          Text('Switch track', style: Theme.of(context).textTheme.titleLarge),
          const Text('All tracks are unlocked with your one-time fee.', style: TextStyle(color: C.muted)),
          const Gap(10),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final p in st.programs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FCard(
                    pad: 12,
                    onTap: () async {
                      Navigator.pop(c);
                      if (p['id'] == current) return;
                      try {
                        await st.switchProgram(s(p['id']));
                        if (context.mounted) toast(context, 'Now viewing ${s(p['name'])}');
                      } on ApiException catch (e) {
                        if (context.mounted) toast(context, e.message, error: true);
                      }
                    },
                    child: Row(children: [
                      Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: hexColor(s(p['color'])), borderRadius: BorderRadius.circular(13)), child: Text(s(p['icon']), style: const TextStyle(fontSize: 22))),
                      const SizedBox(width: 12),
                      Expanded(child: Text(s(p['name']), style: const TextStyle(fontWeight: FontWeight.w700))),
                      if (p['id'] == current) const TagChip('Current', kind: 'g'),
                    ]),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.pid, required this.index, required this.module, required this.state});
  final String pid;
  final int index;
  final J module;
  final ModuleState state;

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final vids = asList(module['videos']), docs = asList(module['docs']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: FCard(
        pad: 0,
        accent: true,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: !state.locked && !state.complete,
            tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            leading: CircleAvatar(
              radius: 17,
              backgroundColor: state.complete ? C.green : state.locked ? C.line : C.ink,
              child: state.complete ? const Icon(Icons.check, size: 18, color: Colors.white) : state.locked ? const Icon(Icons.lock_outline, size: 16, color: C.muted) : Text('${index + 1}', style: const TextStyle(color: C.goldBright, fontWeight: FontWeight.w800)),
            ),
            title: Text(s(module['title']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
            subtitle: Text(state.locked ? 'Locked · finish the earlier modules first' : '${state.done}/${state.total} lessons', style: const TextStyle(fontSize: 12, color: C.muted)),
            children: [
              for (final v in vids)
                ListTile(
                  dense: true,
                  leading: Icon(st.lessonDone(s(v['id'])) ? Icons.check_circle : Icons.play_circle_outline, color: st.lessonDone(s(v['id'])) ? C.green : C.goldDark),
                  title: Text(s(v['title']), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: Text('${v['dur'] ?? 10} min${s(v['fileId']).isNotEmpty ? ' · video' : ''}', style: const TextStyle(fontSize: 12)),
                  trailing: state.locked ? const Icon(Icons.lock_outline, size: 16, color: C.muted) : const Icon(Icons.chevron_right),
                  onTap: () => state.locked ? toast(context, 'Complete the earlier modules first to unlock this one.') : pushPage(context, LessonScreen(pid: pid, lessonId: s(v['id']))),
                ),
              if (docs.isNotEmpty && !state.locked) ...[
                const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 4), child: Align(alignment: Alignment.centerLeft, child: Text('STUDY MATERIALS', style: TextStyle(fontSize: 11, color: C.muted, fontWeight: FontWeight.w800, letterSpacing: 1.2)))),
                for (final d in docs)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.description_outlined, color: C.goldDark),
                    title: Text(s(d['title']), style: const TextStyle(fontSize: 13.5)),
                    subtitle: Text(s(d['type']), style: const TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.download_outlined, size: 20),
                    onTap: () {
                      if (s(d['fileId']).isNotEmpty) {
                        openPortalFile(context, st, s(d['fileId']), s(d['title']));
                      } else if (s(d['url']).isNotEmpty) {
                        openLink(context, s(d['url']));
                      } else {
                        toast(context, 'This material has not been uploaded yet.');
                      }
                    },
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
