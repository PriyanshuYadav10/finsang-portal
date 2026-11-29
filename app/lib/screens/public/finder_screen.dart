import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'apply_screen.dart';
import 'program_detail.dart';

typedef _Opt = (String, Map<String, int>);

/// Four questions, then the track that fits best.
const List<(String, List<_Opt>)> kFinder = [
  ('What do you enjoy most?', [
    ('Building things with logic and code', {'software-development': 3, 'ui-ux-designing': 1}),
    ('Designing how things look and feel', {'ui-ux-designing': 3, 'software-development': 1}),
    ('Creating content and growing audiences', {'digital-marketing': 3, 'ecommerce-management': 1}),
    ('Talking to people and winning clients', {'sales-business-development': 3, 'entrepreneurship': 1}),
    ('Running a store or a business', {'ecommerce-management': 3, 'entrepreneurship': 2}),
  ]),
  ('Which sounds like your best day?', [
    ('Solving a tricky problem', {'software-development': 2, 'ui-ux-designing': 1}),
    ('Sketching an idea people love', {'ui-ux-designing': 2, 'entrepreneurship': 1}),
    ('A campaign that gets noticed', {'digital-marketing': 3}),
    ('Winning a new client', {'sales-business-development': 3}),
    ('Seeing orders come in for my product', {'ecommerce-management': 2, 'entrepreneurship': 2}),
  ]),
  ('What do you want in the next 6 months?', [
    ('A tech job or internship', {'software-development': 3, 'ui-ux-designing': 1}),
    ('A design or product role', {'ui-ux-designing': 3}),
    ('A marketing or growth role', {'digital-marketing': 3, 'sales-business-development': 1}),
    ('A sales or business role', {'sales-business-development': 3}),
    ('My own business or online store', {'entrepreneurship': 3, 'ecommerce-management': 2}),
  ]),
  ('How do you like to learn?', [
    ('Hands-on projects and labs', {'software-development': 1, 'ui-ux-designing': 1, 'ecommerce-management': 1}),
    ('Role-plays and real conversations', {'sales-business-development': 2, 'entrepreneurship': 1}),
    ('Case studies and campaigns', {'digital-marketing': 2, 'entrepreneurship': 1}),
    ('A bit of everything', {}),
  ]),
];

/// Ranks track ids by the answers (index per question). Ties keep the programme order.
List<String> rankTracks(List<String> programIds, List<int> answers) {
  final score = <String, int>{};
  for (var q = 0; q < answers.length && q < kFinder.length; q++) {
    final w = kFinder[q].$2[answers[q]].$2;
    w.forEach((k, v) => score[k] = (score[k] ?? 0) + v);
  }
  final idx = {for (var i = 0; i < programIds.length; i++) programIds[i]: i};
  final ids = [...programIds]..sort((a, b) {
      final d = (score[b] ?? 0) - (score[a] ?? 0);
      return d != 0 ? d : idx[a]! - idx[b]!;
    });
  return ids;
}

class FinderScreen extends StatefulWidget {
  const FinderScreen({super.key});
  @override
  State<FinderScreen> createState() => _FinderScreenState();
}

class _FinderScreenState extends State<FinderScreen> {
  final answers = <int>[];

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final i = answers.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Track finder')),
      body: i >= kFinder.length ? _result(st) : _question(i),
    );
  }

  Widget _question(int i) {
    final q = kFinder[i];
    return Body(children: [
      Text('QUESTION ${i + 1} OF ${kFinder.length}', style: const TextStyle(color: C.muted, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)),
      const Gap(8),
      ProgressBar(i / kFinder.length),
      const Gap(16),
      Text(q.$1, style: Theme.of(context).textTheme.headlineSmall),
      const Gap(14),
      for (var k = 0; k < q.$2.length; k++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FCard(onTap: () => setState(() => answers.add(k)), pad: 16, child: Text(q.$2[k].$1, style: const TextStyle(fontWeight: FontWeight.w700))),
        ),
      if (i > 0) TextButton(onPressed: () => setState(() => answers.removeLast()), child: const Text('← Back')),
    ]);
  }

  Widget _result(AppStore st) {
    final ids = rankTracks(st.programs.map((p) => s(p['id'])).toList(), answers);
    if (ids.isEmpty) return const Empty('No programs available yet.');
    final top = st.program(ids.first)!;
    final second = ids.length > 1 ? st.program(ids[1]) : null;
    return Body(children: [
      const TagChip('YOUR RESULT', kind: 'a'),
      const Gap(10),
      Text('We suggest ${s(top['name'])}', style: Theme.of(context).textTheme.headlineMedium),
      const Gap(14),
      FCard(
        accent: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s(top['icon']), style: const TextStyle(fontSize: 34)),
          const Gap(8),
          Text(s(top['short']), style: const TextStyle(height: 1.5)),
          const Gap(10),
          Wrap(spacing: 8, children: [TagChip('${top['months']} months'), TagChip(s(top['mode']))]),
        ]),
      ),
      if (second != null) ...[const Gap(12), Text('Also a good fit: ${s(second['name'])}. Many students combine two tracks.', style: const TextStyle(color: C.muted))],
      const Gap(8),
      Text('You learn all 5+ tracks for one fee of ${st.rupees(st.fee)}. This is the track to focus on for your capstone and portfolio.', style: const TextStyle(color: C.muted, height: 1.45)),
      const Gap(18),
      FilledButton(onPressed: () => pushPage(context, ApplyScreen(program: s(top['id']), standalone: true)), child: const Text('APPLY NOW')),
      const Gap(10),
      OutlinedButton(onPressed: () => pushPage(context, ProgramDetail(id: s(top['id']))), child: Text('VIEW ${s(top['name']).toUpperCase()}')),
      TextButton(onPressed: () => setState(answers.clear), child: const Text('Retake')),
    ]);
  }
}
