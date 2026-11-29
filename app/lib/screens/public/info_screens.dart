import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'apply_screen.dart';
import 'more_screen.dart' show ContactScreen;

/// About, FAQs, legal pages and the Founder Sprint: the same content as the website (and the same admin edits).

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final a = st.cms['about'] as Map<String, dynamic>? ?? {};
    final cards = asList(a['cards']);
    return Scaffold(
      appBar: AppBar(title: const Text('About us')),
      body: Body(onRefresh: st.bootstrap, children: [
        FCard(
          dark: true,
          pad: 20,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const TagChip('ABOUT FINSANG', kind: 'a'),
            const Gap(12),
            Text(st.fx(a['sub']), style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white, height: 1.25)),
            const Gap(10),
            Text(st.fx(a['intro']), style: const TextStyle(color: Color(0xFFD0CDC2), height: 1.55)),
          ]),
        ),
        const Heading('What guides us'),
        for (var i = 0; i < cards.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FadeIn(
              index: i,
              child: FCard(
                accent: true,
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 46, height: 46, alignment: Alignment.center, decoration: BoxDecoration(color: C.cream, borderRadius: BorderRadius.circular(15)), child: Text(s(cards[i]['icon']), style: const TextStyle(fontSize: 24))),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s(cards[i]['h']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const Gap(4),
                    Text(st.fx(cards[i]['p']), style: const TextStyle(color: Color(0xFF2A2924), height: 1.5)),
                  ])),
                ]),
              ),
            ),
          ),
        const Heading('Quick facts'),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Expanded(child: StatTile('5+', 'Career tracks', icon: Icons.layers_rounded)),
            const Gap(10),
            const Expanded(child: StatTile('3', 'Months', icon: Icons.schedule_rounded)),
            const Gap(10),
            Expanded(child: StatTile(st.rupees(st.fee), 'One-time fee', icon: Icons.payments_rounded)),
          ]),
        ),
        if (!st.loggedIn) ...[
          const Gap(18),
          GoldButton(text: 'APPLY NOW', icon: Icons.arrow_forward_rounded, onTap: () => pushPage(context, const ApplyScreen(standalone: true))),
        ],
      ]),
    );
  }
}

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});
  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final general = (st.cms['faqs'] as List? ?? const []).whereType<List>().map((f) => [st.fx(f.isNotEmpty ? f[0] : ''), st.fx(f.length > 1 ? f[1] : '')]).toList();
    final byTrack = <String, List<List<String>>>{};
    for (final p in st.programs) {
      for (final f in (p['faqs'] as List? ?? const []).whereType<List>()) {
        byTrack.putIfAbsent(s(p['name']), () => []).add([s(f.isNotEmpty ? f[0] : ''), s(f.length > 1 ? f[1] : '')]);
      }
    }
    bool match(List<String> f) => q.isEmpty || '${f[0]} ${f[1]}'.toLowerCase().contains(q.toLowerCase());
    Widget tile(List<String> f) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: FCard(
            pad: 0,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                title: Text(f[0], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(f[1], style: const TextStyle(color: C.muted, height: 1.55))],
              ),
            ),
          ),
        );
    final g = general.where(match).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('FAQs')),
      body: Body(children: [
        TextField(onChanged: (v) => setState(() => q = v), decoration: const InputDecoration(hintText: 'Search the FAQs', prefixIcon: Icon(Icons.search_rounded))),
        const Gap(10),
        if (g.isNotEmpty) const Heading('About the program'),
        for (final f in g) tile(f),
        for (final e in byTrack.entries)
          if (e.value.where(match).isNotEmpty) ...[
            Heading(e.key),
            for (final f in e.value.where(match)) tile(f),
          ],
        if (g.isEmpty && byTrack.values.every((l) => l.where(match).isEmpty)) const Empty('No question matches your search.'),
        const Gap(8),
        OutlinedButton.icon(onPressed: () => pushPage(context, const ContactScreen()), icon: const Icon(Icons.mail_outline_rounded), label: const Text('STILL HAVE A QUESTION? CONTACT US')),
      ]),
    );
  }
}

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.privacy});
  final bool privacy;
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final l = st.cms['legal'] as Map<String, dynamic>? ?? {};
    final items = (l[privacy ? 'privacy' : 'terms'] as List? ?? const []).whereType<List>().toList();
    return Scaffold(
      appBar: AppBar(title: Text(privacy ? 'Privacy policy' : 'Terms & conditions')),
      body: Body(children: [
        for (final it in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s(it.isNotEmpty ? it[0] : ''), style: Theme.of(context).textTheme.titleLarge),
                const Gap(6),
                Text(st.fx(it.length > 1 ? it[1] : ''), style: const TextStyle(height: 1.6, color: Color(0xFF2A2924))),
              ]),
            ),
          ),
        if (s(st.site['email']).isNotEmpty) Text('Questions about this policy? Write to ${s(st.site['email'])}.', style: const TextStyle(color: C.muted)),
      ]),
    );
  }
}

class FounderScreen extends StatelessWidget {
  const FounderScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final f = st.defaults['founder'] as Map<String, dynamic>? ?? {};
    List<List> rows(String k) => (f[k] as List? ?? const []).whereType<List>().toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Founder Sprint')),
      body: Body(children: [
        FCard(
          dark: true,
          pad: 20,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const TagChip('12 WEEKS · MENTOR-GUIDED', kind: 'a'),
            const Gap(12),
            Text('The Founder Sprint', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white)),
            const Gap(8),
            const Text('Want to start a business instead of, or alongside, a job? A structured path from idea to first customers, running in parallel with your tracks.', style: TextStyle(color: Color(0xFFD0CDC2), height: 1.55)),
          ]),
        ),
        const Heading('From idea to first customers'),
        for (final r in rows('phases'))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FCard(
              accent: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s(r[0]), style: const TextStyle(color: C.goldDark, fontWeight: FontWeight.w800)),
                const Gap(4),
                Text(s(r[1]), style: const TextStyle(height: 1.5)),
                const Gap(8),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.inventory_2_outlined, size: 16, color: C.muted), const SizedBox(width: 6), Expanded(child: Text(s(r[2]), style: const TextStyle(color: C.muted, fontSize: 13)))]),
              ]),
            ),
          ),
        const Heading('What you leave with'),
        for (var i = 0; i < rows('deliverables').length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FCard(
              pad: 14,
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('0${i + 1}', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: C.gold)),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s(rows('deliverables')[i][0]), style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text(s(rows('deliverables')[i][1]), style: const TextStyle(color: C.muted, fontSize: 13, height: 1.4)),
                ])),
              ]),
            ),
          ),
        const Heading('How we support you'),
        for (final r in rows('support'))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FCard(pad: 14, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(s(r[0]), style: const TextStyle(fontWeight: FontWeight.w800)), Text(s(r[1]), style: const TextStyle(color: C.muted, fontSize: 13))])),
          ),
        const Gap(6),
        const FCard(pad: 14, child: Text('Good to know: startup support is mentorship and guidance. It does not include investment or funding, and outcomes depend on the founder\'s effort and market conditions. Confirm legal, tax and registration questions with qualified professionals.', style: TextStyle(fontSize: 13, height: 1.5))),
        if (!st.loggedIn) ...[
          const Gap(16),
          GoldButton(text: 'APPLY AND TELL US YOUR IDEA', icon: Icons.rocket_launch_rounded, onTap: () => pushPage(context, const ApplyScreen(standalone: true))),
        ] else ...[
          const Gap(16),
          const Text('Interested in the Founder Sprint? Tell your mentor or the admissions team.', style: TextStyle(color: C.muted, height: 1.45)),
        ],
      ]),
    );
  }
}
