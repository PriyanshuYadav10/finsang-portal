import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/partner.dart';
import 'finder_screen.dart';
import 'more_screen.dart' show VerifyScreen, showCallback;
import 'info_screens.dart';
import 'track_screen.dart';
import 'partners_screen.dart';
import 'program_detail.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onTab});
  final void Function(int) onTab;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final pc = PageController();
  int page = 0;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !pc.hasClients) return;
      pc.animateToPage((page + 1) % 3,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    pc.dispose();
    super.dispose();
  }

  Widget _banner({required Widget child, required List<Color> colors, int idx = 0}) => AnimatedBuilder(
      animation: pc,
      builder: (context, content) {
        final p = (pc.hasClients && pc.position.haveDimensions) ? (pc.page ?? page.toDouble()) : page.toDouble();
        final d = (p - idx).clamp(-1.0, 1.0);
        return Opacity(opacity: 1 - 0.4 * d.abs(), child: Transform.scale(scale: 1 - 0.06 * d.abs(), child: Transform.translate(offset: Offset(-d * 26, 0), child: content)));
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors),
            borderRadius: BorderRadius.circular(18)),
        child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(children: [
              const Positioned.fill(
                  child: IgnorePointer(
                      child: CustomPaint(painter: OrbitPainter()))),
              Padding(padding: const EdgeInsets.all(20), child: child)
            ])),
      ));

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final onTab = widget.onTab;
    final hero = st.cms['hero'] is Map
        ? Map<String, dynamic>.from(st.cms['hero'] as Map)
        : <String, dynamic>{};
    String pick(String k, String d) => s(hero[k]).isEmpty ? d : s(hero[k]);
    final title =
        pick('title', 'Start Your Career in Finance, Banking & Tech-Commerce');
    final highlight = pick('highlight', 'with Finsang 360°');
    final stories = asList(st.cms['stories'])
        .where((x) => s(x['name']).isNotEmpty && s(x['quote']).isNotEmpty)
        .toList();
    final ann = st.cms['announcement'] is Map
        ? Map<String, dynamic>.from(st.cms['announcement'] as Map)
        : <String, dynamic>{};
    final off = st.mrp > st.fee ? ((1 - st.fee / st.mrp) * 100).round() : 0;

    return Body(onRefresh: st.bootstrap, pad: 0, stagger: false, children: [
      if (ann['enabled'] != false)
        Container(
          color: const Color(0xFFFBF1D9),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Text(
              s(ann['text']).isEmpty
                  ? '🎓 Admissions open for the next batch. Limited seats per program.'
                  : s(ann['text']),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: C.goldDark,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700)),
        ),
      const Gap(12),
      SizedBox(
        height: 252,
        child: PageView(
            controller: pc,
            onPageChanged: (i) => setState(() => page = i),
            children: [
              _banner(
          idx: 0,
          colors: const [Color(0xFF26231A), Color(0xFF0C0C0A)],
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const TagChip('FINSANG 360° CAREER PROGRAM', kind: 'a'),
                        const Gap(10),
                        Text(title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                    color: Colors.white,
                                    height: 1.2,
                                    fontSize: 21)),
                        Text(highlight,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(color: C.goldBright, fontSize: 21)),
                        const Spacer(),
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (st.mrp > st.fee)
                                Text(st.rupees(st.mrp),
                                    style: const TextStyle(
                                        color: Color(0xFF8F8D85),
                                        decoration:
                                            TextDecoration.lineThrough)),
                              if (st.mrp > st.fee) const SizedBox(width: 8),
                              CountUp(
                                  value: st.fee,
                                  builder: (v) => Text(st.rupees(v),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                              color: C.goldBright,
                                              fontSize: 24))),
                              const SizedBox(width: 8),
                              if (off > 0)
                                PopIn(
                                    delay: const Duration(milliseconds: 700),
                                    child: Container(
                                    margin: const EdgeInsets.only(bottom: 3),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(
                                        color: C.green,
                                        borderRadius: BorderRadius.circular(6)),
                                    child: Text('$off% OFF',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11)))),
                              const Spacer(),
                              FilledButton(
                                  onPressed: () => onTab(3),
                                  style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 18, vertical: 12)),
                                  child: const Text('APPLY')),
                            ]),
                      ])),
              _banner(
          idx: 1,
          colors: const [Color(0xFF2B2A33), Color(0xFF111118)],
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const TagChip('TRACK FINDER', kind: 'a'),
                        const Gap(10),
                        Text('Not sure which track suits you?',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(color: Colors.white, fontSize: 21)),
                        const Gap(8),
                        const Text(
                            'Answer four quick questions and we will suggest where to focus.',
                            style: TextStyle(
                                color: Color(0xFFBDBAB0), height: 1.45)),
                        const Spacer(),
                        FilledButton.icon(
                            onPressed: () =>
                                pushPage(context, const FinderScreen()),
                            icon: const Icon(Icons.auto_awesome_rounded,
                                size: 18),
                            label: const Text('FIND MY TRACK')),
                      ])),
              _banner(
          idx: 2,
          colors: const [Color(0xFF3A2F12), Color(0xFF14110A)],
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const TagChip('ONE PROGRAM · 4 ORGANIZATIONS',
                            kind: 'a'),
                        const Gap(10),
                        Text('Learn with industry partners',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(color: Colors.white, fontSize: 21)),
                        const Gap(8),
                        const Text(
                            'Finsang, GrainZap, Growtech and SkyWorlds bring real projects, mentors and hiring conversations.',
                            style: TextStyle(
                                color: Color(0xFFD0CDC2), height: 1.45)),
                        const Spacer(),
                        FilledButton.icon(
                            onPressed: () => onTab(2),
                            icon: const Icon(Icons.handshake_rounded, size: 18),
                            label: const Text('MEET THE PARTNERS')),
                      ])),
            ]),
      ),
      const Gap(8),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < 3; i++)
          AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == page ? 22 : 7,
              height: 7,
              decoration: BoxDecoration(
                  color: i == page ? C.gold : const Color(0xFFD8D5C8),
                  borderRadius: BorderRadius.circular(7)))
      ]),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Heading('Explore'),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            childAspectRatio: 0.82,
            children: [
              FadeIn(
                  index: 0,
                  child: ServiceTile(Icons.school_rounded, 'Courses',
                      onTap: () => onTab(1))),
              FadeIn(
                  index: 1,
                  child: ServiceTile(
                      Icons.auto_awesome_rounded, 'Find my track',
                      onTap: () => pushPage(context, const FinderScreen()))),
              FadeIn(
                  index: 2,
                  child: ServiceTile(Icons.handshake_rounded, 'Partners',
                      onTap: () => onTab(2))),
              FadeIn(
                  index: 3,
                  child: ServiceTile(
                      Icons.rocket_launch_rounded, 'Founder Sprint',
                      onTap: () => pushPage(context, const FounderScreen()))),
              FadeIn(
                  index: 4,
                  child: ServiceTile(Icons.edit_note_rounded, 'Apply',
                      onTap: () => onTab(3))),
              FadeIn(
                  index: 5,
                  child: ServiceTile(Icons.search_rounded, 'Track application',
                      onTap: () => pushPage(context, const TrackScreen()))),
              FadeIn(
                  index: 6,
                  child: ServiceTile(
                      Icons.verified_rounded, 'Verify certificate',
                      onTap: () => pushPage(context, const VerifyScreen()))),
              FadeIn(
                  index: 7,
                  child: ServiceTile(Icons.support_agent_rounded, 'Call back',
                      onTap: () => showCallback(context))),
            ],
          ),
          Heading('Skill Courses',
              sub: 'One fee unlocks every track',
              action: TextButton(
                  onPressed: () => onTab(1), child: const Text('View all'))),
        ]),
      ),
      SizedBox(
        height: 300,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: st.programs.isEmpty ? 3 : st.programs.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (c, i) {
            if (st.programs.isEmpty) return const SkeletonCard();
            final p = st.programs[i];
            return FadeIn(
                index: i,
                child: CourseCard(
                    width: 262,
                    height: 288,
                    course: p,
                    partner: st.partnerById(s(p['partner'])),
                    onTap: () =>
                        pushPage(context, ProgramDetail(id: s(p['id'])))));
          },
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Gap(8),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 18, 14, 8),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: C.line),
                boxShadow: [
                  BoxShadow(
                      color: C.ink.withValues(alpha: 0.05),
                      blurRadius: 16,
                      offset: const Offset(0, 6))
                ]),
            child: Column(children: [
              const Text('IN ASSOCIATION WITH',
                  style: TextStyle(
                      color: C.goldDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 10.5,
                      letterSpacing: 1.8)),
              const SizedBox(height: 4),
              Text('One program, ${st.partners.length} organizations',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final p in st.partners)
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onTab(2),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                                shape: BoxShape.circle, gradient: C.goldGrad),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                  shape: BoxShape.circle, color: Colors.white),
                              child: SizedBox(
                                  width: 46,
                                  height: 46,
                                  child: FittedBox(
                                      fit: BoxFit.contain,
                                      child: PartnerLogo(p, size: 46))),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                              s(p['short']).isEmpty
                                  ? s(p['name'])
                                  : s(p['short']),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 11.5)),
                          const SizedBox(height: 2),
                          Text(s(p['role']).replaceAll(' Partner', ''),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: C.muted, fontSize: 10, height: 1.2)),
                        ]),
                      ),
                    ),
                  ),
              ]),
              const Divider(height: 22),
              TextButton.icon(
                  onPressed: () => onTab(2),
                  icon: const Text('Meet all partners'),
                  label: const Icon(Icons.arrow_forward_rounded, size: 16)),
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
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                                child: Text('“${s(x['quote'])}”',
                                    overflow: TextOverflow.fade,
                                    style: const TextStyle(height: 1.5))),
                            const Gap(8),
                            Row(children: [
                              CircleAvatar(
                                  radius: 17,
                                  backgroundColor: C.ink,
                                  child: Text(
                                      s(x['name'])
                                          .characters
                                          .first
                                          .toUpperCase(),
                                      style: const TextStyle(
                                          color: C.goldBright,
                                          fontWeight: FontWeight.w800))),
                              const SizedBox(width: 10),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text(s(x['name']),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800)),
                                    Text(
                                        [s(x['role']), s(x['city'])]
                                            .where((e) => e.isNotEmpty)
                                            .join(' · '),
                                        style: const TextStyle(
                                            color: C.muted, fontSize: 12.5))
                                  ])),
                            ]),
                          ]),
                    ),
                  );
                },
              ),
            ),
          ],
          const Gap(14),
          const Center(
              child: Text(
                  '*Placement assistance is not a guarantee of employment.',
                  style: TextStyle(color: C.muted, fontSize: 12),
                  textAlign: TextAlign.center)),
        ]),
      ),
    ]);
  }
}
