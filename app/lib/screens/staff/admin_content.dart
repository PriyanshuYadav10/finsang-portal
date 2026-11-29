import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'admin_programs.dart';

// ---------------------------------------------------------------------------
// Store-level content operations. Each one copies the FULL program, changes it and saves it again.
// ---------------------------------------------------------------------------

List<J> _ls(J p, String k) {
  final l = asList(p[k]);
  p[k] = l;
  return l;
}

extension ContentAdmin on AppStore {
  Future<void> editProgram(String pid, void Function(J p) change) async {
    final cur = program(pid);
    if (cur == null) throw ApiException('Program not found.');
    final p = deepCopy(cur);
    change(p);
    await saveRecord('programs', p);
  }

  static final _urlRe = RegExp(r'^https?://', caseSensitive: false);

  String _checkUrl(String u, {bool required = false}) {
    u = u.trim();
    if (u.isEmpty && !required) return '';
    if (!_urlRe.hasMatch(u)) throw ApiException('Links must start with http:// or https://');
    return u;
  }

  Future<String> addModule(String pid, String title) async {
    if (title.trim().isEmpty) throw ApiException('Module title is required.');
    final id = uid('M');
    await editProgram(pid, (p) => _ls(p, 'modules').add({'id': id, 'title': title.trim(), 'videos': [], 'docs': []}));
    return id;
  }

  Future<void> renameModule(String pid, String mid, String title) async {
    if (title.trim().isEmpty) throw ApiException('Module title is required.');
    await editProgram(pid, (p) {
      for (final m in _ls(p, 'modules')) {
        if (m['id'] == mid) m['title'] = title.trim();
      }
    });
  }

  Future<void> moveModule(String pid, String mid, int delta) => editProgram(pid, (p) {
        final l = _ls(p, 'modules');
        final i = l.indexWhere((m) => m['id'] == mid), j = i + delta;
        if (i < 0 || j < 0 || j >= l.length) return;
        final m = l.removeAt(i);
        l.insert(j, m);
      });

  /// Adds or updates a lesson. [v]: id (empty = new), title, url, dur (minutes), desc. Uploaded video files (fileId) are kept.
  Future<void> saveLesson(String pid, String mid, J v) async {
    if (s(v['title']).trim().isEmpty) throw ApiException('Lesson title is required.');
    final url = _checkUrl(s(v['url']));
    await editProgram(pid, (p) {
      final mods = _ls(p, 'modules');
      final id = s(v['id']);
      for (final m in mods) {
        final vids = _ls(m, 'videos');
        final i = vids.indexWhere((x) => x['id'] == id);
        if (id.isNotEmpty && i >= 0) {
          vids[i] = {...vids[i], 'title': s(v['title']).trim(), 'url': url, 'dur': n(v['dur'], 10).clamp(1, 1000), 'desc': s(v['desc']).trim()};
          return;
        }
      }
      final m = mods.firstWhere((m) => m['id'] == mid, orElse: () => throw ApiException('Module not found.'));
      _ls(m, 'videos').add({'id': uid('V'), 'title': s(v['title']).trim(), 'url': url, 'dur': n(v['dur'], 10).clamp(1, 1000), 'desc': s(v['desc']).trim()});
    });
  }

  /// Adds or updates study material. [v]: id (empty = new), title, type (PDF/PPT/DOC/ZIP/LINK), url.
  Future<void> saveMaterial(String pid, String mid, J v) async {
    if (s(v['title']).trim().isEmpty) throw ApiException('Material title is required.');
    final url = _checkUrl(s(v['url']));
    final type = const ['PDF', 'PPT', 'DOC', 'ZIP', 'LINK'].contains(s(v['type'])) ? s(v['type']) : 'PDF';
    await editProgram(pid, (p) {
      final mods = _ls(p, 'modules');
      final id = s(v['id']);
      for (final m in mods) {
        final docs = _ls(m, 'docs');
        final i = docs.indexWhere((x) => x['id'] == id);
        if (id.isNotEmpty && i >= 0) {
          docs[i] = {...docs[i], 'title': s(v['title']).trim(), 'type': type, 'url': url};
          return;
        }
      }
      final m = mods.firstWhere((m) => m['id'] == mid, orElse: () => throw ApiException('Module not found.'));
      _ls(m, 'docs').add({'id': uid('D'), 'title': s(v['title']).trim(), 'type': type, 'fileId': '', 'url': url});
    });
  }

  /// [v]: id (empty = new), title, desc, due (YYYY-MM-DD or empty), marks.
  Future<void> saveAssignment(String pid, J v) async {
    if (s(v['title']).trim().isEmpty) throw ApiException('Assignment title is required.');
    final due = s(v['due']).trim();
    if (due.isNotEmpty && !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(due)) throw ApiException('Due date must look like 2026-12-31.');
    await editProgram(pid, (p) {
      final l = _ls(p, 'assignments');
      final id = s(v['id']);
      final i = id.isEmpty ? -1 : l.indexWhere((x) => x['id'] == id);
      final rec = {'title': s(v['title']).trim(), 'desc': s(v['desc']).trim(), 'due': due, 'marks': n(v['marks'], 25).clamp(1, 1000)};
      if (i >= 0) {
        l[i] = {...l[i], ...rec};
      } else {
        l.add({'id': uid('A'), 'fileId': '', ...rec});
      }
    });
  }

  /// [v]: id (empty = new), q, opts (2-5 strings), a (index of the correct option), mid.
  Future<void> saveQuestion(String pid, J v) async {
    final opts = (v['opts'] as List? ?? const []).map((e) => s(e).trim()).where((e) => e.isNotEmpty).toList();
    final a = n(v['a']);
    if (s(v['q']).trim().isEmpty) throw ApiException('Question text is required.');
    if (opts.length < 2 || opts.length > 5) throw ApiException('Each question needs 2 to 5 options.');
    if (a < 0 || a >= opts.length) throw ApiException('Choose which option is correct.');
    await editProgram(pid, (p) {
      final l = _ls(p, 'quiz');
      final id = s(v['id']);
      final i = id.isEmpty ? -1 : l.indexWhere((x) => x['id'] == id);
      final rec = {'q': s(v['q']).trim(), 'opts': opts, 'a': a, 'mid': s(v['mid'])};
      if (i >= 0) {
        l[i] = {...l[i], ...rec};
      } else {
        l.add({'id': uid('Q'), ...rec});
      }
    });
  }

  /// kind: module, video, doc, assignment or quiz.
  Future<void> deleteContentItem(String pid, String kind, String id) => editProgram(pid, (p) {
        switch (kind) {
          case 'module':
            _ls(p, 'modules').removeWhere((m) => m['id'] == id);
            _ls(p, 'quiz').removeWhere((q) => q['mid'] == id);
          case 'video':
            for (final m in _ls(p, 'modules')) {
              _ls(m, 'videos').removeWhere((x) => x['id'] == id);
            }
          case 'doc':
            for (final m in _ls(p, 'modules')) {
              _ls(m, 'docs').removeWhere((x) => x['id'] == id);
            }
          case 'assignment':
            _ls(p, 'assignments').removeWhere((x) => x['id'] == id);
          case 'quiz':
            _ls(p, 'quiz').removeWhere((x) => x['id'] == id);
        }
      });
}

// ---------------------------------------------------------------------------
// Screens
// ---------------------------------------------------------------------------

/// Picks the program whose content to edit (admins: all, teachers: their own).
class AdminContentScreen extends StatelessWidget {
  const AdminContentScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final list = st.editablePrograms();
    return Scaffold(
      appBar: AppBar(title: const Text('Learning content')),
      body: Body(onRefresh: st.bootstrap, children: [
        const Heading('Learning content', sub: 'Choose a program to edit its modules, lessons, material, assignments and quiz.'),
        if (list.isEmpty) const Empty('No programs to edit yet.', icon: Icons.menu_book_outlined),
        for (final p in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FCard(
              pad: 14,
              onTap: () => pushPage(context, ProgramContentScreen(s(p['id']))),
              child: Row(children: [
                Container(width: 46, height: 46, alignment: Alignment.center, decoration: BoxDecoration(color: hexColor(s(p['color'])), borderRadius: BorderRadius.circular(14)), child: Text(s(p['icon']), style: const TextStyle(fontSize: 24))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s(p['name']), style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text('${asList(p['modules']).length} modules · ${st.videosOf(s(p['id'])).length} lessons · ${asList(p['quiz']).length} questions', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: C.muted),
              ]),
            ),
          ),
      ]),
    );
  }
}

class ProgramContentScreen extends StatefulWidget {
  const ProgramContentScreen(this.programId, {super.key});
  final String programId;
  @override
  State<ProgramContentScreen> createState() => _ProgramContentScreenState();
}

class _ProgramContentScreenState extends State<ProgramContentScreen> {
  bool busy = false;

  Future<void> _do(Future<void> Function() job) async {
    setState(() => busy = true);
    await cmsRun(context, job);
    if (mounted) setState(() => busy = false);
  }

  Future<void> _module(AppStore st, {J? m}) async {
    final r = await cmsAsk(context, m == null ? 'Add module' : 'Rename module', [CmsField('title', 'Module title', init: s(m?['title']), max: 200)]);
    if (r == null) return;
    await _do(() => m == null ? st.addModule(widget.programId, r['title']!) : st.renameModule(widget.programId, s(m['id']), r['title']!));
  }

  Future<void> _lesson(AppStore st, String mid, {J? v}) async {
    final r = await cmsAsk(
      context,
      v == null ? 'Add lesson' : 'Edit lesson',
      [
        CmsField('title', 'Lesson title', init: s(v?['title']), max: 200),
        CmsField('url', 'Video link (https://...)', init: s(v?['url']), hint: 'YouTube, Vimeo or any video link. Uploading video files is only possible on the website admin console.'),
        CmsField('dur', 'Duration (minutes)', init: s(v?['dur']).isEmpty ? '10' : s(v?['dur']), number: true),
        CmsField('desc', 'Description', init: s(v?['desc']), lines: 2, max: 1000),
      ],
    );
    if (r == null) return;
    await _do(() => st.saveLesson(widget.programId, mid, {...r, 'id': s(v?['id'])}));
  }

  Future<void> _material(AppStore st, String mid, {J? v}) async {
    final r = await cmsAsk(
      context,
      v == null ? 'Add study material' : 'Edit study material',
      [
        CmsField('title', 'Title', init: s(v?['title']), max: 200),
        CmsField('type', 'Type', init: s(v?['type']).isEmpty ? 'PDF' : s(v?['type']), options: [for (final t in ['PDF', 'PPT', 'DOC', 'ZIP', 'LINK']) [t, t]]),
        CmsField('url', 'Link (https://...)', init: s(v?['url']), hint: s(v?['fileId']).isNotEmpty ? 'A file is already uploaded for this item. File uploads are web-only.' : 'Link to the file (Drive, Dropbox, website). File uploads are only possible on the website admin console.'),
      ],
    );
    if (r == null) return;
    await _do(() => st.saveMaterial(widget.programId, mid, {...r, 'id': s(v?['id'])}));
  }

  Future<void> _assignment(AppStore st, {J? v}) async {
    final r = await cmsAsk(context, v == null ? 'Add assignment' : 'Edit assignment', [
      CmsField('title', 'Title', init: s(v?['title']), max: 200),
      CmsField('desc', 'Instructions', init: s(v?['desc']), lines: 3, max: 3000),
      CmsField('due', 'Due date', init: s(v?['due']), hint: 'YYYY-MM-DD, for example ${todayIso()}'),
      CmsField('marks', 'Marks', init: s(v?['marks']).isEmpty ? '25' : s(v?['marks']), number: true),
    ]);
    if (r == null) return;
    await _do(() => st.saveAssignment(widget.programId, {...r, 'id': s(v?['id'])}));
  }

  Future<void> _question(AppStore st, {J? v}) async {
    final mods = st.modulesOf(widget.programId);
    final opts = (v?['opts'] as List? ?? const []).map((e) => s(e)).toList();
    final r = await cmsAsk(
      context,
      v == null ? 'Add question' : 'Edit question',
      [
        CmsField('q', 'Question', init: s(v?['q']), lines: 2, max: 1000),
        for (var i = 0; i < 5; i++) CmsField('o$i', 'Option ${i + 1}${i < 2 ? '' : ' (optional)'}', init: i < opts.length ? opts[i] : '', max: 300),
        CmsField('a', 'Correct option', init: '${n(v?['a'])}', options: [for (var i = 0; i < 5; i++) ['$i', 'Option ${i + 1}']]),
        if (mods.isNotEmpty) CmsField('mid', 'Module', init: s(v?['mid']), options: [for (final m in mods) [s(m['id']), s(m['title'])]]),
      ],
    );
    if (r == null) return;
    // the correct option is picked by its slot; blanks are dropped, so recount
    final slot = int.parse(r['a']!);
    final all = [for (var i = 0; i < 5; i++) r['o$i']!.trim()];
    if (all[slot].isEmpty) {
      if (mounted) toast(context, 'The correct option cannot be empty.', error: true);
      return;
    }
    final kept = [for (var i = 0; i < 5; i++) if (all[i].isNotEmpty) i];
    await _do(() => st.saveQuestion(widget.programId, {
          'id': s(v?['id']), 'q': r['q'], 'opts': [for (final i in kept) all[i]], 'a': kept.indexOf(slot), 'mid': r['mid'] ?? '',
        }));
  }

  Future<void> _delete(AppStore st, String kind, String id, String what) async {
    if (!await cmsConfirm(context, 'Delete $what?', kind == 'module' ? 'This also removes its lessons, material and questions.' : 'This cannot be undone.')) return;
    await _do(() => st.deleteContentItem(widget.programId, kind, id));
  }

  Widget _row(IconData icon, String title, String sub, {VoidCallback? onEdit, VoidCallback? onDelete}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          IconTile(icon, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (sub.isNotEmpty) Text(sub, style: const TextStyle(color: C.muted, fontSize: 12)),
            ]),
          ),
          if (onEdit != null) IconButton(visualDensity: VisualDensity.compact, onPressed: onEdit, icon: const Icon(Icons.edit_outlined, size: 20)),
          if (onDelete != null) IconButton(visualDensity: VisualDensity.compact, onPressed: onDelete, icon: const Icon(Icons.delete_outline, size: 20, color: C.red)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final p = st.program(widget.programId);
    if (p == null) return Scaffold(appBar: AppBar(title: const Text('Content')), body: const Empty('Program not found.'));
    final pid = widget.programId;
    final mods = asList(p['modules']);
    final assigns = asList(p['assignments']);
    final quiz = asList(p['quiz']);
    return Scaffold(
      appBar: AppBar(title: Text(s(p['name']), overflow: TextOverflow.ellipsis)),
      body: Body(onRefresh: st.bootstrap, children: [
        if (busy) const Padding(padding: EdgeInsets.only(bottom: 10), child: LinearProgressIndicator(color: C.gold)),
        FCard(
          dark: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${s(p['icon'])} ${s(p['name'])}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
            const Gap(4),
            Text('${mods.length} modules · ${st.videosOf(pid).length} lessons · ${assigns.length} assignments · ${quiz.length} questions', style: const TextStyle(color: Color(0xFFA9A79D), fontSize: 12.5)),
            const Gap(8),
            const Text('Lessons and material are added as links here. To upload video or document files, use the website admin console.', style: TextStyle(color: Color(0xFFA9A79D), fontSize: 12, height: 1.4)),
          ]),
        ),
        Heading('Modules', action: TextButton.icon(onPressed: busy ? null : () => _module(st), icon: const Icon(Icons.add), label: const Text('Module'))),
        if (mods.isEmpty) const Empty('No modules yet. Add one to start the curriculum.', icon: Icons.view_list_outlined),
        for (var i = 0; i < mods.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FCard(
              pad: 4,
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                  childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  title: Text('${i + 1}. ${s(mods[i]['title'])}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${asList(mods[i]['videos']).length} lessons · ${asList(mods[i]['docs']).length} materials', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                  trailing: PopupMenuButton<String>(
                    enabled: !busy,
                    onSelected: (a) {
                      final id = s(mods[i]['id']);
                      switch (a) {
                        case 'rename':
                          _module(st, m: mods[i]);
                        case 'up':
                          _do(() => st.moveModule(pid, id, -1));
                        case 'down':
                          _do(() => st.moveModule(pid, id, 1));
                        case 'del':
                          _delete(st, 'module', id, 'module');
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'rename', child: Text('Rename')),
                      if (i > 0) const PopupMenuItem(value: 'up', child: Text('Move up')),
                      if (i < mods.length - 1) const PopupMenuItem(value: 'down', child: Text('Move down')),
                      const PopupMenuItem(value: 'del', child: Text('Delete module')),
                    ],
                  ),
                  children: [
                    for (final v in asList(mods[i]['videos']))
                      _row(Icons.play_circle_outline, s(v['title']), '${s(v['dur'])} min · ${s(v['fileId']).isNotEmpty ? 'Video file uploaded' : s(v['url']).isNotEmpty ? 'Link added' : 'No video yet'}',
                          onEdit: busy ? null : () => _lesson(st, s(mods[i]['id']), v: v), onDelete: busy ? null : () => _delete(st, 'video', s(v['id']), 'lesson')),
                    for (final d in asList(mods[i]['docs']))
                      _row(Icons.description_outlined, s(d['title']), '${s(d['type'])} · ${s(d['fileId']).isNotEmpty ? 'File uploaded' : s(d['url']).isNotEmpty ? 'Link added' : 'No file yet'}',
                          onEdit: busy ? null : () => _material(st, s(mods[i]['id']), v: d), onDelete: busy ? null : () => _delete(st, 'doc', s(d['id']), 'material')),
                    if (asList(mods[i]['videos']).isEmpty && asList(mods[i]['docs']).isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('Nothing here yet.', style: TextStyle(color: C.muted))),
                    const Gap(6),
                    Wrap(spacing: 8, runSpacing: 6, children: [
                      OutlinedButton.icon(onPressed: busy ? null : () => _lesson(st, s(mods[i]['id'])), icon: const Icon(Icons.play_arrow, size: 18), label: const Text('Lesson')),
                      OutlinedButton.icon(onPressed: busy ? null : () => _material(st, s(mods[i]['id'])), icon: const Icon(Icons.attach_file, size: 18), label: const Text('Material')),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        Heading('Assignments', action: TextButton.icon(onPressed: busy ? null : () => _assignment(st), icon: const Icon(Icons.add), label: const Text('Add'))),
        FCard(
          child: Column(children: [
            if (assigns.isEmpty) const Text('No assignments yet.', style: TextStyle(color: C.muted)),
            for (final a in assigns)
              _row(Icons.assignment_outlined, s(a['title']), '${s(a['due']).isEmpty ? 'No due date' : 'Due ${fmtDate(s(a['due']))}'} · ${s(a['marks'])} marks',
                  onEdit: busy ? null : () => _assignment(st, v: a), onDelete: busy ? null : () => _delete(st, 'assignment', s(a['id']), 'assignment')),
          ]),
        ),
        Heading('Quiz questions', sub: '${quiz.length} in the question bank', action: TextButton.icon(onPressed: busy ? null : () => _question(st), icon: const Icon(Icons.add), label: const Text('Add'))),
        FCard(
          child: Column(children: [
            if (quiz.isEmpty) const Text('No questions yet.', style: TextStyle(color: C.muted)),
            for (final q in quiz)
              _row(Icons.help_outline, s(q['q']), '${(q['opts'] as List? ?? const []).length} options · module: ${s(mods.firstWhere((m) => m['id'] == q['mid'], orElse: () => {'title': 'General'})['title'])}',
                  onEdit: busy ? null : () => _question(st, v: q), onDelete: busy ? null : () => _delete(st, 'quiz', s(q['id']), 'question')),
          ]),
        ),
      ]),
    );
  }
}
