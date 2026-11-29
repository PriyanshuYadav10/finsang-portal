import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/files.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key});
  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  String filter = 'Submitted';

  Future<void> _grade(AppStore st, J sub) async {
    final a = st.assignmentsOf(s(sub['pid'])).firstWhere((x) => x['id'] == sub['aid'], orElse: () => {'marks': 100});
    final max = n(a['marks'], 100);
    final marks = TextEditingController(text: sub['marks'] == null ? '' : '${sub['marks']}');
    final fb = TextEditingController(text: s(sub['feedback']));
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Evaluate ${s(sub['name'])}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: marks, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Marks (out of $max)')),
          const Gap(10),
          TextField(controller: fb, maxLines: 3, decoration: const InputDecoration(labelText: 'Feedback for the student')),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Save'))],
      ),
    );
    if (ok != true) return;
    final m = int.tryParse(marks.text.trim());
    if (m == null || m < 0 || m > max) {
      if (mounted) toast(context, 'Enter marks between 0 and $max.', error: true);
      return;
    }
    try {
      await st.gradeSubmission(sub, m, fb.text.trim());
      if (mounted) toast(context, 'Evaluation saved ✓');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final all = st.col('submissions').reversed.toList();
    final list = all.where((x) => filter == 'All' || x['status'] == filter).toList();
    return Body(onRefresh: st.bootstrap, children: [
      SizedBox(
        height: 38,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final f in ['Submitted', 'Evaluated', 'All'])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(label: Text(f), selected: filter == f, onSelected: (_) => setState(() => filter = f), selectedColor: C.gold, labelStyle: TextStyle(fontWeight: FontWeight.w700, color: filter == f ? C.ink : C.muted), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
            ),
        ]),
      ),
      const Gap(12),
      if (list.isEmpty) const Empty('Nothing to review here.', icon: Icons.task_alt),
      for (final x in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FCard(
            accent: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text(s(x['title']), style: const TextStyle(fontWeight: FontWeight.w800))), TagChip(s(x['status']), kind: x['status'] == 'Evaluated' ? 'g' : 't')]),
              Text('${s(x['name'])} · ${st.pname(s(x['pid']))} · ${fmtDate(s(x['date']))}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
              if (s(x['note']).isNotEmpty && s(x['note']) != '—') Padding(padding: const EdgeInsets.only(top: 6), child: Text(s(x['note']), style: const TextStyle(fontSize: 13))),
              const Gap(8),
              Wrap(spacing: 8, children: [
                if (s(x['link']).isNotEmpty) ActionChip(avatar: const Icon(Icons.link, size: 16), label: const Text('Open link'), onPressed: () => openLink(context, s(x['link']))),
                if (s(x['fileId']).isNotEmpty) ActionChip(avatar: const Icon(Icons.attach_file, size: 16), label: Text(s(x['file']).isEmpty ? 'File' : s(x['file']), overflow: TextOverflow.ellipsis), onPressed: () => openPortalFile(context, st, s(x['fileId']), s(x['file']))),
              ]),
              if (x['status'] == 'Evaluated') Padding(padding: const EdgeInsets.only(top: 6), child: Text('Scored ${x['marks']} · ${s(x['feedback'])}', style: const TextStyle(color: C.green, fontWeight: FontWeight.w600))),
              const Gap(8),
              OutlinedButton(onPressed: () => _grade(st, x), child: Text(x['status'] == 'Evaluated' ? 'EDIT EVALUATION' : 'EVALUATE')),
            ]),
          ),
        ),
    ]);
  }
}
