import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/partner.dart';
import 'apply_screen.dart';
import 'partners_screen.dart';

/// A course page in the style of the Skill India app: banner, title, partner, quick enrol, then Course Details / Additional Details / Topics tabs.
class ProgramDetail extends StatefulWidget {
  const ProgramDetail({super.key, required this.id});
  final String id;
  @override
  State<ProgramDetail> createState() => _ProgramDetailState();
}

class _ProgramDetailState extends State<ProgramDetail> {
  final phone = TextEditingController();
  int tab = 0;
  bool more = false;

  Widget _detail(IconData icon, String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 22, color: C.goldDark),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(k, style: const TextStyle(color: C.muted, fontSize: 13)), const SizedBox(height: 2), Text(v, style: const TextStyle(fontWeight: FontWeight.w800, height: 1.35))])),
        ]),
      );

  Widget _list(String title, List items, {IconData icon = Icons.check_circle_outline_rounded}) {
    if (items.isEmpty) return const SizedBox();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: FCard(
        pad: 16,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
          const SizedBox(height: 8),
          for (final x in items)
            Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, size: 18, color: C.green), const SizedBox(width: 10), Expanded(child: Text(s(x), style: const TextStyle(height: 1.4)))])),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final p = st.program(widget.id);
    if (p == null) return Scaffold(appBar: AppBar(), body: const Empty('Program not found.'));
    final partner = st.partnerById(s(p['partner']));
    final mods = asList(p['modules']);
    final lessons = mods.fold<int>(0, (a, m) => a + asList(m['videos']).length);
    final overview = s(p['overview']);
    final long = overview.length > 230;
    final faqs = (p['faqs'] as List? ?? const []).whereType<List>().toList();
    final base = hexColor(s(p['color']));
    final pn = partner == null ? '' : (s(partner['short']).isEmpty ? s(partner['name']) : s(partner['short']));

    final tabs = ['Course Details', 'Additional Details', 'Topics'];
    Widget content;
    if (tab == 0) {
      content = Column(children: [
        FCard(pad: 16, child: Column(children: [
          if (partner != null) _detail(Icons.business_center_outlined, 'Training Partner', s(partner['name'])),
          _detail(Icons.schedule_rounded, 'Duration', '${p['months']} months · hybrid learning'),
          _detail(Icons.layers_outlined, 'Category', s(p['cat'])),
          _detail(Icons.play_lesson_outlined, 'Learning content', '${mods.length} modules · $lessons lessons'),
          _detail(Icons.payments_outlined, 'Fee', 'Included in the one-time fee of ${st.rupees(st.fee)} (all tracks)'),
          _detail(Icons.workspace_premium_outlined, 'Certification', 'Verifiable Finsang certificate on meeting the completion criteria'),
        ])),
        const Gap(14),
        _list('What you will learn', p['outcomes'] as List? ?? const []),
        if ((p['skills'] as List? ?? const []).isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 14), child: FCard(pad: 16, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Skills you will build', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)), const SizedBox(height: 10), Wrap(spacing: 8, runSpacing: 8, children: [for (final x in p['skills'] as List) TagChip(s(x), kind: 'a')])]))),
        _list('Career roles', p['careers'] as List? ?? const [], icon: Icons.work_outline_rounded),
      ]);
    } else if (tab == 1) {
      content = Column(children: [
        _list('Who it is for', p['eligibility'] as List? ?? const [], icon: Icons.person_outline_rounded),
        _list('How you are assessed', p['assess'] as List? ?? const [], icon: Icons.fact_check_outlined),
        if (s(p['live']).isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 14), child: FCard(pad: 16, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Live project', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)), const SizedBox(height: 6), Text(s(p['live']), style: const TextStyle(height: 1.5))]))),
        for (final f in faqs)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FCard(pad: 0, child: Theme(data: Theme.of(context).copyWith(dividerColor: Colors.transparent), child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 14),
              title: Text(s(f.isNotEmpty ? f[0] : ''), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(s(f.length > 1 ? f[1] : ''), style: const TextStyle(height: 1.5, color: C.muted))],
            ))),
          ),
        if (partner != null) FCard(pad: 14, onTap: () => pushPage(context, const PartnersScreen()), child: Row(children: [PartnerLogo(partner, size: 44), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('DELIVERED WITH', style: TextStyle(color: C.goldDark, fontWeight: FontWeight.w800, fontSize: 10.5, letterSpacing: 1.3)), Text(pn, style: const TextStyle(fontWeight: FontWeight.w800)), Text(s(partner['role']), style: const TextStyle(color: C.muted, fontSize: 12.5))])), const Icon(Icons.chevron_right_rounded, color: C.muted)])),
      ]);
    } else {
      content = Column(children: [
        for (var i = 0; i < mods.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FCard(pad: 0, child: Theme(data: Theme.of(context).copyWith(dividerColor: Colors.transparent), child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 14),
              leading: CircleAvatar(radius: 15, backgroundColor: C.ink, child: Text('${i + 1}', style: const TextStyle(color: C.goldBright, fontWeight: FontWeight.w800, fontSize: 13))),
              title: Text(s(mods[i]['title']), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
              subtitle: Text('${asList(mods[i]['videos']).length} lessons', style: const TextStyle(fontSize: 12, color: C.muted)),
              children: [for (final v in asList(mods[i]['videos'])) ListTile(dense: true, leading: const Icon(Icons.play_circle_outline_rounded, size: 20, color: C.goldDark), title: Text(s(v['title']), style: const TextStyle(fontSize: 13.5)))],
            ))),
          ),
        if (mods.isEmpty) const Empty('The curriculum will be published soon.'),
      ]);
    }

    return Scaffold(
      appBar: AppBar(title: Text(s(p['name']))),
      body: ListView(padding: EdgeInsets.zero, children: [
        Stack(children: [
          Container(
            height: 190,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [base, Color.lerp(base, Colors.white, 0.6)!])),
            child: Text(s(p['icon']), style: const TextStyle(fontSize: 86)),
          ),
          Positioned(right: 0, top: 0, child: Container(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9), decoration: const BoxDecoration(color: Color(0xFF1F2F86), borderRadius: BorderRadius.only(bottomLeft: Radius.circular(12))), child: Text(s(p['mode']).isEmpty ? 'Online' : s(p['mode']), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)))),
        ]),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(s(p['name']), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontFamily: null, fontWeight: FontWeight.w800, fontSize: 24, height: 1.2))),
              IconButton.filledTonal(onPressed: () => launchUrl(Uri.parse('https://wa.me/?text=${Uri.encodeComponent('${s(p['name'])} · Finsang 360° Career Program: ${st.api.baseUrl}')}'), mode: LaunchMode.externalApplication), icon: const Icon(Icons.share_outlined)),
            ]),
            const Gap(12),
            Row(children: [
              if (pn.isNotEmpty) Flexible(child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6), border: Border.all(color: C.line), boxShadow: [BoxShadow(color: C.ink.withValues(alpha: 0.05), blurRadius: 6, offset: const Offset(0, 2))]), child: Text(pn, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)))),
              if (pn.isNotEmpty) const SizedBox(width: 14),
              const Icon(Icons.verified_user_rounded, size: 18, color: C.green),
              const SizedBox(width: 5),
              const Flexible(child: Text('Included in your fee', style: TextStyle(color: C.green, fontWeight: FontWeight.w700))),
            ]),
            const Gap(14),
            Row(children: [
              const Icon(Icons.layers_rounded, size: 18, color: C.goldDark),
              const SizedBox(width: 6),
              Text('${mods.length} modules', style: const TextStyle(color: C.muted)),
              const SizedBox(width: 16),
              const Icon(Icons.play_lesson_rounded, size: 18, color: C.goldDark),
              const SizedBox(width: 6),
              Text('$lessons lessons', style: const TextStyle(color: C.muted)),
            ]),
            const Gap(12),
            Row(children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7), decoration: BoxDecoration(color: const Color(0xFFEFEEE9), borderRadius: BorderRadius.circular(16)), child: Text(s(p['cat']), style: const TextStyle(fontWeight: FontWeight.w600))),
              const SizedBox(width: 12),
              const Icon(Icons.schedule_rounded, size: 18, color: C.muted),
              const SizedBox(width: 5),
              Text('${p['months']} months', style: const TextStyle(color: C.muted)),
            ]),
            const Gap(14),
            Text(more || !long ? overview : '${overview.substring(0, 230).trimRight()}… ', style: const TextStyle(height: 1.55, fontSize: 15, color: Color(0xFF3A3933))),
            if (long) InkWell(onTap: () => setState(() => more = !more), child: Padding(padding: const EdgeInsets.only(top: 4), child: Text(more ? 'READ LESS' : 'READ MORE', style: const TextStyle(color: C.goldDark, fontWeight: FontWeight.w800)))),
            const Gap(18),
            if (!st.loggedIn)
              Row(children: [
                Expanded(child: TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(hintText: 'Mobile number', prefixIcon: Icon(Icons.call_outlined)))),
                const SizedBox(width: 10),
                FilledButton(onPressed: () => pushPage(context, ApplyScreen(program: widget.id, standalone: true, phone: phone.text.trim())), style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17)), child: const Text('ENROLL')),
              ]),
          ]),
        ),
        const Gap(8),
        Container(
          color: Colors.white,
          child: Row(children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(child: InkWell(onTap: () => setState(() => tab = i), child: Container(padding: const EdgeInsets.symmetric(vertical: 14), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: tab == i ? C.goldDark : C.line, width: tab == i ? 2.5 : 1))), child: Text(tabs[i], textAlign: TextAlign.center, style: TextStyle(fontWeight: tab == i ? FontWeight.w800 : FontWeight.w600, color: tab == i ? C.goldDark : C.ink, fontSize: 13.5))))),
          ]),
        ),
        Padding(padding: const EdgeInsets.all(16), child: content),
        const Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 28), child: Text('One fee unlocks all 5+ tracks. You choose a focus track for your capstone and portfolio. Placement assistance is not a guarantee of employment.', style: TextStyle(color: C.muted, fontSize: 12.5, height: 1.5))),
      ]),
    );
  }
}
