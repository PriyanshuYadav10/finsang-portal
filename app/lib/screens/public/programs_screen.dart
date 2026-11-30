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
      Heading('Skill Courses', sub: '${list.length} ${list.length == 1 ? 'course' : 'courses'} · one fee unlocks them all'),
      const Gap(8),
      if (list.isEmpty) const Empty('No programs match your search.'),
      for (var i = 0; i < list.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: FadeIn(index: i, child: CourseCard(course: list[i], partner: st.partnerById(s(list[i]['partner'])), onTap: () => pushPage(context, ProgramDetail(id: s(list[i]['id']))))),
        ),
    ]);
  }
}
