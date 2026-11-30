import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/partner.dart';
import 'public/info_screens.dart';
import 'public/partners_screen.dart';
import 'public/program_detail.dart';
import 'student/lesson_screen.dart';

/// Search courses, lessons, partners and FAQs.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final t = q.trim().toLowerCase();
    bool m(String x) => x.toLowerCase().contains(t);
    final programs = t.isEmpty ? <J>[] : st.programs.where((p) => m('${p['name']} ${p['short']} ${p['cat']} ${(p['skills'] as List? ?? const []).join(' ')}')).toList();
    final partners = t.isEmpty ? <J>[] : st.partners.where((p) => m('${p['name']} ${p['short']} ${p['role']} ${p['desc']}')).toList();
    final faqs = t.isEmpty ? <List>[] : (st.cms['faqs'] as List? ?? const []).whereType<List>().where((f) => m('${f.isNotEmpty ? f[0] : ''} ${f.length > 1 ? f[1] : ''}')).toList();
    final lessons = <J>[];
    final me = st.isStudent ? st.studentRec() : null;
    if (t.isNotEmpty && me != null) lessons.addAll(st.videosOf(s(me['program'])).where((v) => m('${v['title']} ${v['desc'] ?? ''}')).take(8));
    final none = t.isNotEmpty && programs.isEmpty && partners.isEmpty && faqs.isEmpty && lessons.isEmpty;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(autofocus: true, onChanged: (v) => setState(() => q = v), decoration: const InputDecoration(hintText: 'Search courses, lessons, partners, FAQs', border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false)),
      ),
      body: Body(children: [
        if (t.isEmpty) const Empty('Type to search courses, lessons, partners and FAQs.', icon: Icons.search_rounded),
        if (none) const Empty('Nothing matches your search.', icon: Icons.search_off_rounded),
        if (programs.isNotEmpty) ...[
          const Heading('Courses'),
          for (final p in programs)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: FCard(pad: 12, onTap: () => pushPage(context, ProgramDetail(id: s(p['id']))), child: Row(children: [
              Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: hexColor(s(p['color'])), borderRadius: BorderRadius.circular(12)), child: Text(s(p['icon']), style: const TextStyle(fontSize: 22))),
              const SizedBox(width: 12),
              Expanded(child: Text(s(p['name']), style: const TextStyle(fontWeight: FontWeight.w700))),
              const Icon(Icons.chevron_right_rounded, color: C.muted),
            ]))),
        ],
        if (lessons.isNotEmpty) ...[
          const Heading('Your lessons'),
          for (final v in lessons)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: FCard(pad: 12, onTap: () => pushPage(context, LessonScreen(pid: s(me!['program']), lessonId: s(v['id']))), child: Row(children: [
              const IconTile(Icons.play_circle_outline_rounded, size: 40),
              const SizedBox(width: 12),
              Expanded(child: Text(s(v['title']), style: const TextStyle(fontWeight: FontWeight.w700))),
            ]))),
        ],
        if (partners.isNotEmpty) ...[
          const Heading('Partners'),
          for (final p in partners)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: FCard(pad: 12, onTap: () => pushPage(context, const PartnersScreen()), child: Row(children: [
              PartnerLogo(p, size: 40),
              const SizedBox(width: 12),
              Expanded(child: Text(s(p['short']).isEmpty ? s(p['name']) : s(p['short']), style: const TextStyle(fontWeight: FontWeight.w700))),
            ]))),
        ],
        if (faqs.isNotEmpty) ...[
          const Heading('FAQs'),
          for (final f in faqs.take(6))
            Padding(padding: const EdgeInsets.only(bottom: 8), child: FCard(pad: 12, onTap: () => pushPage(context, const FaqScreen()), child: Text(st.fx(f[0]), style: const TextStyle(fontWeight: FontWeight.w700)))),
        ],
      ]),
    );
  }
}
