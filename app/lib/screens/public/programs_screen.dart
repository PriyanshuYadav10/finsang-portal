import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'program_detail.dart';

class ProgramsScreen extends StatefulWidget {
  const ProgramsScreen({super.key});
  @override
  State<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends State<ProgramsScreen> {
  String q = '';
  String cat = 'All';

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final cats = ['All', ...{...st.programs.map((p) => s(p['cat'])).where((c) => c.isNotEmpty)}];
    final list = st.programs.where((p) {
      final t = '${p['name']} ${p['short']} ${p['cat']}'.toLowerCase();
      return (cat == 'All' || p['cat'] == cat) && t.contains(q.toLowerCase());
    }).toList();
    return Body(onRefresh: st.bootstrap, children: [
      TextField(onChanged: (v) => setState(() => q = v), decoration: const InputDecoration(hintText: 'Search programs', prefixIcon: Icon(Icons.search))),
      const Gap(10),
      SizedBox(
        height: 38,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final c in cats)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(c),
                selected: cat == c,
                onSelected: (_) => setState(() => cat = c),
                selectedColor: C.gold,
                labelStyle: TextStyle(fontWeight: FontWeight.w700, color: cat == c ? C.ink : C.muted),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
        ]),
      ),
      const Gap(12),
      Text('${list.length} programs', style: const TextStyle(color: C.muted)),
      const Gap(8),
      if (list.isEmpty) const Empty('No programs match your search.'),
      for (final p in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: FadeIn(child: FCard(
            accent: true,
            onTap: () => pushPage(context, ProgramDetail(id: s(p['id']))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(width: 56, height: 56, alignment: Alignment.center, decoration: BoxDecoration(color: hexColor(s(p['color'])), borderRadius: BorderRadius.circular(18)), child: Text(s(p['icon']), style: const TextStyle(fontSize: 28))),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s(p['name']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const Gap(4),
                Text(s(p['short']), maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 13, height: 1.4)),
                const Gap(8),
                Wrap(spacing: 6, children: [TagChip('${p['months']} months'), TagChip(s(p['mode'])), TagChip(s(p['cat']), kind: 'a')]),
              ])),
            ]),
          )),
        ),
    ]);
  }
}
