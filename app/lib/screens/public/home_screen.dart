import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/partner.dart';
import 'finder_screen.dart';
import 'more_screen.dart' show showCallback;
import 'partners_screen.dart';
import 'program_detail.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onTab});
  final void Function(int) onTab;

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final hero = st.cms['hero'] is Map ? Map<String, dynamic>.from(st.cms['hero'] as Map) : <String, dynamic>{};
    String pick(String k, String d) => s(hero[k]).isEmpty ? d : s(hero[k]);
    final title = pick('title', 'Start Your Career in Finance, Banking & Tech-Commerce');
    final highlight = pick('highlight', 'with Finsang 360°');
    final lead = pick('lead', 'One program, 5+ career tracks. Structured learning, live projects and mentor support, with career guidance and placement assistance.')
        .replaceAll('{months}', '3').replaceAll('{fee}', st.rupees(st.fee)).replaceAll('{count}', '5+');
    final stories = asList(st.cms['stories']).where((x) => s(x['name']).isNotEmpty && s(x['quote']).isNotEmpty).toList();
    final partners = st.partners;
    final ann = st.cms['announcement'] is Map ? Map<String, dynamic>.from(st.cms['announcement'] as Map) : <String, dynamic>{};

    final off = st.mrp > st.fee ? ((1 - st.fee / st.mrp) * 100).round() : 0;
    return Body(onRefresh: st.bootstrap, pad: 0, children: [
      if (ann['enabled'] != false)
        Container(
          decoration: const BoxDecoration(gradient: C.goldGrad),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Text(s(ann['text']).isEmpty ? '🎓 Admissions open for the next batch. Limited seats per program.' : s(ann['text']),
              textAlign: TextAlign.center, style: const TextStyle(color: C.ink, fontSize: 12.5, fontWeight: FontWeight.w700)),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: FadeIn(
          child: FCard(
            dark: true,
            pad: 22,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const TagChip('FINSANG 360° CAREER PROGRAM', kind: 'a'),
              const Gap(16),
              Text(title, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white, height: 1.18)),
              ShaderMask(
                shaderCallback: (r) => C.goldGrad.createShader(r),
                child: Text(highlight, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white, height: 1.3)),
              ),
              const Gap(12),
              Text(lead, style: const TextStyle(color: Color(0xFFD0CDC2), height: 1.55)),
              const Gap(18),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                if (st.mrp > st.fee) Text(st.rupees(st.mrp), style: const TextStyle(color: Color(0xFF8F8D85), decoration: TextDecoration.lineThrough, fontSize: 16)),
                if (st.mrp > st.fee) const SizedBox(width: 10),
                Text(st.rupees(st.fee), style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: C.goldBright)),
                const SizedBox(width: 10),
                if (off > 0) Container(margin: const EdgeInsets.only(bottom: 6), padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: C.green, borderRadius: BorderRadius.circular(8)), child: Text('$off% OFF', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11.5))),
              ]),
              const Text('one-time fee · all 5+ tracks', style: TextStyle(color: Color(0xFF9F9C91), fontSize: 12.5)),
              const Gap(18),
              GoldButton(text: 'APPLY NOW', icon: Icons.arrow_forward_rounded, onTap: () => onTab(2)),
              const Gap(10),
              OutlinedButton(
                onPressed: () => pushPage(context, const FinderScreen()),
                style: OutlinedButton.styleFrom(foregroundColor: C.goldBright, side: const BorderSide(color: C.gold), minimumSize: const Size.fromHeight(52)),
                child: const Text('FIND MY TRACK'),
              ),
            ]),
          ),
        ),
      ),
      const Gap(14),
      SizedBox(
        height: 40,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
          for (final t in ['✓ Verifiable certificate', '✓ Live projects', '✓ Mentor support', '✓ Placement assistance*'])
            Container(margin: const EdgeInsets.only(right: 8), padding: const EdgeInsets.symmetric(horizontal: 14), alignment: Alignment.center, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: C.line)), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5))),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FadeIn(
            index: 1,
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: StatTile('${st.programs.length}', 'Career tracks', icon: Icons.layers_rounded)),
                const Gap(10),
                const Expanded(child: StatTile('3', 'Months', icon: Icons.schedule_rounded)),
                const Gap(10),
                Expanded(child: StatTile('${partners.isEmpty ? 4 : partners.length}', 'Partners', icon: Icons.handshake_rounded)),
              ]),
            ),
          ),
          Heading('Choose your track', sub: 'One fee unlocks all tracks', action: TextButton(onPressed: () => onTab(1), child: const Text('See all'))),
          SizedBox(
            height: 190,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: st.programs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (c, i) {
                final p = st.programs[i];
                return FadeIn(index: i, child: TrackCard(width: 170, icon: s(p['icon']), name: s(p['name']), meta: '${p['months']} months · ${s(p['mode'])}', color: s(p['color']), onTap: () => pushPage(context, ProgramDetail(id: s(p['id'])))));
              },
            ),
          ),
          const Gap(20),
          FCard(
            dark: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const TagChip('TRACK FINDER', kind: 'a'),
              const Gap(10),
              Text('Not sure which track suits you?', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white)),
              const Gap(6),
              const Text('Answer four quick questions and we will suggest where to focus.', style: TextStyle(color: Color(0xFFBDBAB0))),
              const Gap(14),
              GoldButton(text: 'FIND MY TRACK', icon: Icons.auto_awesome_rounded, onTap: () => pushPage(context, const FinderScreen())),
            ]),
          ),
          if (stories.isNotEmpty) ...[
            const Heading('Stories from our learners'),
            SizedBox(
              height: 200,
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
                        Row(children: [
                          CircleAvatar(radius: 17, backgroundColor: C.ink, child: Text(s(x['name']).characters.first.toUpperCase(), style: const TextStyle(color: C.goldBright, fontWeight: FontWeight.w800))),
                          const SizedBox(width: 10),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(s(x['name']), style: const TextStyle(fontWeight: FontWeight.w800)),
                            Text([s(x['role']), s(x['city'])].where((e) => e.isNotEmpty).join(' · '), style: const TextStyle(color: C.muted, fontSize: 12.5)),
                          ])),
                        ]),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ],
          const Gap(8),
          FCard(
            pad: 16,
            child: Row(children: [
              const IconTile(Icons.support_agent_rounded, size: 48),
              const SizedBox(width: 14),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Get free career guidance', style: TextStyle(fontWeight: FontWeight.w800)), Text('A counsellor will call you back.', style: TextStyle(color: C.muted, fontSize: 12.5))])),
              FilledButton(onPressed: () => showCallback(context), style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)), child: const Text('CALL ME')),
            ]),
          ),
          Heading('Our program partners', sub: '${st.partners.length} organizations, one program', action: TextButton(onPressed: () => pushPage(context, const PartnersScreen()), child: const Text('Meet all'))),
          SizedBox(
            height: 154,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: st.partners.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (c, i) {
                final p = st.partners[i];
                return FadeIn(
                  index: i,
                  child: SizedBox(
                    width: 190,
                    child: FCard(
                      onTap: () => pushPage(context, const PartnersScreen()),
                      accent: true,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        PartnerLogo(p, size: 46),
                        const Spacer(),
                        Text(s(p['short']).isEmpty ? s(p['name']) : s(p['short']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text(s(p['role']), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 12)),
                      ]),
                    ),
                  ),
                );
              },
            ),
          ),
          const Gap(8),
          const Center(child: Text('*Placement assistance is not a guarantee of employment.', style: TextStyle(color: C.muted, fontSize: 12), textAlign: TextAlign.center)),
        ]),
      ),
    ]);
  }
}
