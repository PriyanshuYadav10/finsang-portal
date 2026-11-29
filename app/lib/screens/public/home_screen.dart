import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'finder_screen.dart';
import 'program_detail.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onTab});
  final void Function(int) onTab;

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final hero = st.content['hero'] is Map ? Map<String, dynamic>.from(st.content['hero'] as Map) : <String, dynamic>{};
    String pick(String k, String d) => s(hero[k]).isEmpty ? d : s(hero[k]);
    final title = pick('title', 'Start Your Career in Finance, Banking & Tech-Commerce');
    final highlight = pick('highlight', 'with Finsang 360°');
    final lead = pick('lead', 'One program, 5+ career tracks. Structured learning, live projects and mentor support, with career guidance and placement assistance.')
        .replaceAll('{months}', '3').replaceAll('{fee}', st.rupees(st.fee)).replaceAll('{count}', '5+');
    final stories = asList(st.content['stories']).where((x) => s(x['name']).isNotEmpty && s(x['quote']).isNotEmpty).toList();
    final partners = asList(st.content['partners']);
    final ann = st.content['announcement'] is Map ? Map<String, dynamic>.from(st.content['announcement'] as Map) : <String, dynamic>{};

    return Body(onRefresh: st.bootstrap, pad: 0, children: [
      if (ann['enabled'] != false)
        Container(
          color: C.ink2,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Text(s(ann['text']).isEmpty ? '🎓 Admissions open for the next batch. Limited seats per program.' : s(ann['text']),
              textAlign: TextAlign.center, style: const TextStyle(color: C.goldBright, fontSize: 12.5)),
        ),
      Container(
        width: double.infinity,
        decoration: const BoxDecoration(color: C.ink, gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment(0.3, 0.35), colors: [Color(0x33D4AF37), C.ink])),
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 30),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const TagChip('FINSANG 360° CAREER PROGRAM', kind: 'a'),
          const Gap(16),
          Text(title, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white, height: 1.18)),
          Text(highlight, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: C.goldBright, height: 1.3)),
          const Gap(12),
          Text(lead, style: const TextStyle(color: Color(0xFFD0CDC2), height: 1.55)),
          const Gap(18),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (st.mrp > st.fee) Text(st.rupees(st.mrp), style: const TextStyle(color: Color(0xFF8F8D85), decoration: TextDecoration.lineThrough, fontSize: 16)),
            if (st.mrp > st.fee) const SizedBox(width: 10),
            Text(st.rupees(st.fee), style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: C.goldBright)),
            const SizedBox(width: 8),
            const Padding(padding: EdgeInsets.only(bottom: 5), child: Text('one-time fee', style: TextStyle(color: Color(0xFF9F9C91), fontSize: 12.5))),
          ]),
          const Gap(18),
          Row(children: [
            Expanded(child: FilledButton(onPressed: () => onTab(2), child: const Text('APPLY NOW'))),
            const SizedBox(width: 10),
            Expanded(
                child: OutlinedButton(
                    onPressed: () => pushPage(context, const FinderScreen()),
                    style: OutlinedButton.styleFrom(foregroundColor: C.goldBright, side: const BorderSide(color: C.gold)),
                    child: const Text('FIND MY TRACK'))),
          ]),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: StatTile('${st.programs.length}', 'Career tracks', icon: Icons.layers_outlined)),
              const Gap(10),
              const Expanded(child: StatTile('3', 'Months', icon: Icons.schedule)),
              const Gap(10),
              Expanded(child: StatTile('${partners.isEmpty ? 4 : partners.length}', 'Partners', icon: Icons.handshake_outlined)),
            ]),
          ),
          Heading('Choose your track', sub: 'One fee unlocks all tracks', action: TextButton(onPressed: () => onTab(1), child: const Text('See all'))),
          SizedBox(
            height: 176,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: st.programs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (c, i) {
                final p = st.programs[i];
                return SizedBox(
                  width: 210,
                  child: FCard(
                    onTap: () => pushPage(context, ProgramDetail(id: s(p['id']))),
                    accent: true,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s(p['icon']), style: const TextStyle(fontSize: 30)),
                      const Gap(8),
                      Text(s(p['name']), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      const Spacer(),
                      Text('${p['months']} months · ${s(p['mode'])}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                    ]),
                  ),
                );
              },
            ),
          ),
          const Gap(18),
          FCard(
            dark: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const TagChip('TRACK FINDER', kind: 'a'),
              const Gap(10),
              Text('Not sure which track suits you?', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white)),
              const Gap(6),
              const Text('Answer four quick questions and we will suggest where to focus.', style: TextStyle(color: Color(0xFFBDBAB0))),
              const Gap(12),
              FilledButton(onPressed: () => pushPage(context, const FinderScreen()), child: const Text('FIND MY TRACK →')),
            ]),
          ),
          if (stories.isNotEmpty) ...[
            const Heading('Stories from our learners'),
            SizedBox(
              height: 190,
              child: PageView.builder(
                controller: PageController(viewportFraction: .9),
                itemCount: stories.length,
                itemBuilder: (c, i) {
                  final x = stories[i];
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: FCard(
                      accent: true,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: Text('“${s(x['quote'])}”', overflow: TextOverflow.fade, style: const TextStyle(height: 1.5))),
                        const Gap(8),
                        Text(s(x['name']), style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text([s(x['role']), s(x['city'])].where((e) => e.isNotEmpty).join(' · '), style: const TextStyle(color: C.muted, fontSize: 12.5)),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ],
          if (partners.isNotEmpty) ...[
            const Heading('Program partners'),
            ...partners.where((p) => p['id'] != 'finsang').map((p) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FCard(
                    pad: 14,
                    child: Row(children: [
                      CircleAvatar(backgroundColor: C.ink, child: Text(s(p['mono']).isEmpty ? s(p['name']).characters.first : s(p['mono']), style: const TextStyle(color: C.goldBright, fontWeight: FontWeight.w800))),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(s(p['short']).isEmpty ? s(p['name']) : s(p['short']), style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text(s(p['role']), style: const TextStyle(color: C.muted, fontSize: 12.5)),
                      ])),
                    ]),
                  ),
                )),
          ],
          const Gap(8),
          Center(child: Text('Placement assistance is not a guarantee of employment.', style: const TextStyle(color: C.muted, fontSize: 12), textAlign: TextAlign.center)),
        ]),
      ),
    ]);
  }
}
