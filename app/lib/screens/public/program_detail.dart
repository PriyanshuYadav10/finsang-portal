import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/partner.dart';
import 'apply_screen.dart';
import 'partners_screen.dart';

class ProgramDetail extends StatelessWidget {
  const ProgramDetail({super.key, required this.id});
  final String id;

  Widget _list(String title, List items, {IconData icon = Icons.check_circle_outline}) {
    if (items.isEmpty) return const SizedBox();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Heading(title),
      FCard(
        pad: 14,
        child: Column(children: [
          for (final x in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, size: 18, color: C.green),
                const SizedBox(width: 10),
                Expanded(child: Text(s(x), style: const TextStyle(height: 1.4))),
              ]),
            ),
        ]),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final p = st.program(id);
    if (p == null) return Scaffold(appBar: AppBar(), body: const Empty('Program not found.'));
    final mods = asList(p['modules']);
    final faqs = (p['faqs'] as List? ?? const []).whereType<List>().toList();
    return Scaffold(
      appBar: AppBar(title: Text(s(p['name']))),
      bottomNavigationBar: st.loggedIn ? null : SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: () => pushPage(context, ApplyScreen(program: id, standalone: true)),
            child: Text('APPLY · ${st.rupees(st.fee)} ONE-TIME FEE'),
          ),
        ),
      ),
      body: Body(children: [
        FCard(
          dark: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s(p['icon']), style: const TextStyle(fontSize: 38)),
            const Gap(8),
            Text(s(p['name']), style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white)),
            const Gap(8),
            Text(s(p['short']), style: const TextStyle(color: Color(0xFFBDBAB0), height: 1.5)),
            const Gap(12),
            Wrap(spacing: 8, runSpacing: 6, children: [TagChip('${p['months']} months', kind: 'a'), TagChip(s(p['mode']), kind: 'a'), TagChip(s(p['cat']), kind: 'a')]),
          ]),
        ),
        if (st.partnerById(s(p['partner'])) != null) ...[
          const Gap(12),
          FCard(
            pad: 14,
            onTap: () => pushPage(context, const PartnersScreen()),
            child: Row(children: [
              PartnerLogo(st.partnerById(s(p['partner']))!, size: 44),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('DELIVERED WITH', style: TextStyle(color: C.goldDark, fontWeight: FontWeight.w800, fontSize: 10.5, letterSpacing: 1.3)),
                Text(s(st.partnerById(s(p['partner']))!['short']).isEmpty ? s(st.partnerById(s(p['partner']))!['name']) : s(st.partnerById(s(p['partner']))!['short']), style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(s(st.partnerById(s(p['partner']))!['role']), style: const TextStyle(color: C.muted, fontSize: 12.5)),
              ])),
              const Icon(Icons.chevron_right_rounded, color: C.muted),
            ]),
          ),
        ],
        const Heading('Overview'),
        Text(s(p['overview']), style: const TextStyle(height: 1.6, color: Color(0xFF2A2924))),
        _list('What you will learn', p['outcomes'] as List? ?? const []),
        if ((p['skills'] as List? ?? const []).isNotEmpty) ...[
          const Heading('Skills you will build'),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final x in p['skills'] as List) TagChip(s(x), kind: 'a')]),
        ],
        _list('Career roles', p['careers'] as List? ?? const [], icon: Icons.work_outline),
        if (mods.isNotEmpty) ...[
          Heading('Curriculum', sub: '${mods.length} modules'),
          for (var i = 0; i < mods.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FCard(
                pad: 0,
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                    title: Text('${i + 1}. ${s(mods[i]['title'])}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                    subtitle: Text('${asList(mods[i]['videos']).length} lessons', style: const TextStyle(fontSize: 12, color: C.muted)),
                    children: [
                      for (final v in asList(mods[i]['videos']))
                        ListTile(dense: true, leading: const Icon(Icons.play_circle_outline, size: 20, color: C.goldDark), title: Text(s(v['title']), style: const TextStyle(fontSize: 13.5))),
                    ],
                  ),
                ),
              ),
            ),
        ],
        _list('How you are assessed', p['assess'] as List? ?? const [], icon: Icons.fact_check_outlined),
        _list('Who it is for', p['eligibility'] as List? ?? const [], icon: Icons.person_outline),
        if (faqs.isNotEmpty) ...[
          const Heading('FAQs'),
          for (final f in faqs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FCard(
                pad: 0,
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                  title: Text(s(f.isNotEmpty ? f[0] : ''), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [Text(s(f.length > 1 ? f[1] : ''), style: const TextStyle(height: 1.5, color: C.muted))],
                ),
              ),
            ),
        ],
        const Gap(6),
        const Text('One fee unlocks all 5+ tracks. You choose a focus track for your capstone and portfolio. Placement assistance is not a guarantee of employment.', style: TextStyle(color: C.muted, fontSize: 12.5, height: 1.5)),
        const Gap(60),
      ]),
    );
  }
}
