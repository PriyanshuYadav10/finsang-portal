import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

// ---------------------------------------------------------------------------
// Small shared helpers for the content-management screens
// ---------------------------------------------------------------------------

/// One input of [cmsAsk]. [options] ([value, label] pairs) turns it into a dropdown.
class CmsField {
  const CmsField(this.key, this.label, {this.init = '', this.lines = 1, this.options, this.number = false, this.hint, this.max});
  final String key, label, init;
  final int lines;
  final List<List<String>>? options;
  final bool number;
  final String? hint;
  final int? max;
}

/// Shows a dialog with the given fields. Returns the values by key, or null if cancelled.
Future<Map<String, String>?> cmsAsk(BuildContext context, String title, List<CmsField> fields, {String save = 'Save', String? note}) => showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _AskDialog(title: title, fields: fields, save: save, note: note),
    );

class _AskDialog extends StatefulWidget {
  const _AskDialog({required this.title, required this.fields, required this.save, this.note});
  final String title, save;
  final String? note;
  final List<CmsField> fields;
  @override
  State<_AskDialog> createState() => _AskDialogState();
}

class _AskDialogState extends State<_AskDialog> {
  late final Map<String, TextEditingController> ctl = {for (final f in widget.fields) f.key: TextEditingController(text: f.init)};

  @override
  void dispose() {
    for (final c in ctl.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (widget.note != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(widget.note!, style: const TextStyle(color: C.muted, fontSize: 12.5, height: 1.4))),
              for (final f in widget.fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: f.options != null
                      ? DropdownButtonFormField<String>(isExpanded: true, 
                          initialValue: f.options!.any((o) => o[0] == f.init) ? f.init : f.options!.first[0],
                          
                          decoration: InputDecoration(labelText: f.label),
                          items: [for (final o in f.options!) DropdownMenuItem(value: o[0], child: Text(o[1], overflow: TextOverflow.ellipsis))],
                          onChanged: (v) => ctl[f.key]!.text = v ?? '',
                        )
                      : TextField(
                          controller: ctl[f.key],
                          minLines: f.lines,
                          maxLines: f.lines == 1 ? 1 : f.lines + 3,
                          maxLength: f.max,
                          keyboardType: f.number ? TextInputType.number : (f.lines > 1 ? TextInputType.multiline : TextInputType.text),
                          decoration: InputDecoration(labelText: f.label, helperText: f.hint, helperMaxLines: 3, counterText: ''),
                        ),
                ),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final out = {for (final f in widget.fields) f.key: ctl[f.key]!.text};
              for (final f in widget.fields) {
                if (f.options != null && out[f.key]!.isEmpty) out[f.key] = f.options!.any((o) => o[0] == f.init) ? f.init : f.options!.first[0];
              }
              Navigator.pop(context, out);
            },
            child: Text(widget.save),
          ),
        ],
      );
}

Future<bool> cmsConfirm(BuildContext context, String title, String body, {String yes = 'Delete'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(yes))],
    ),
  );
  return r == true;
}

/// Runs a save, shows server errors as a toast, and returns true when it worked.
Future<bool> cmsRun(BuildContext context, Future<void> Function() job, {String? ok}) async {
  try {
    await job();
    if (ok != null && context.mounted) toast(context, ok);
    return true;
  } on ApiException catch (e) {
    if (context.mounted) toast(context, e.message, error: true);
  } catch (e) {
    if (context.mounted) toast(context, 'Something went wrong: $e', error: true);
  }
  return false;
}

List<String> cmsLines(String v) => v.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

/// A deep copy of a JSON-like value, so edits never touch the store before they are saved.
J deepCopy(J m) => Map<String, dynamic>.from(jsonDecode(jsonEncode(m)) as Map);

// ---------------------------------------------------------------------------
// Store-level program operations (testable without widgets)
// ---------------------------------------------------------------------------

extension ProgramAdmin on AppStore {
  /// 'Digital Marketing 101' -> 'digital-marketing-101' (made unique among existing programs).
  String newProgramId(String name) {
    var id = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    if (id.length < 2) id = 'program-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';
    if (id.length > 60) id = id.substring(0, 60);
    while (program(id) != null) {
      id = '$id-2';
    }
    return id;
  }

  int enrolledIn(String pid) => col('students').where((x) => x['program'] == pid).length;

  /// Programs the signed-in staff member may edit content for.
  List<J> editablePrograms() {
    if (role == 'admin' || perms.contains('*')) return programs;
    final mine = (me?['programs'] as List? ?? const []).map((e) => s(e)).toSet();
    return programs.where((p) => mine.contains(p['id'])).toList();
  }

  Future<void> setProgramPublished(String id, bool published) async {
    final p = program(id);
    if (p == null) throw ApiException('Program not found.');
    await saveRecord('programs', {...deepCopy(p), 'published': published});
  }

  /// Copies the program, applies [fields] and saves the FULL object.
  Future<void> updateProgramFields(String id, J fields) async {
    final p = program(id);
    if (p == null) throw ApiException('Program not found.');
    await saveRecord('programs', {...deepCopy(p), ...fields});
  }

  /// Creates a program with one empty module; returns the new id.
  Future<String> createProgram(J fields) async {
    final name = s(fields['name']).trim();
    if (name.isEmpty) throw ApiException('Program name is required.');
    final id = newProgramId(name);
    final rec = {
      'icon': '🎓', 'color': '#f3ecd9', 'cat': 'Technology', 'months': 3, 'mode': 'Hybrid', 'partner': 'finsang', 'mentor': '', 'short': '', 'overview': '', 'live': '',
      'published': true, 'order': programs.length,
      'skills': [], 'careers': [], 'topics': [], 'outcomes': [], 'assess': [], 'eligibility': [], 'roadmap': [], 'links': [], 'faqs': [],
      ...fields,
      'id': id,
      'name': name,
      'modules': [{'id': '$id-M0', 'title': 'Module 1: Getting Started', 'videos': [], 'docs': []}],
      'assignments': [], 'quiz': [], 'papers': [],
    };
    await saveRecord('programs', rec);
    return id;
  }

  /// Deletes a program. Students enrolled? The server refuses with its own message.
  Future<void> removeProgram(String id) => deleteRecord('programs', id);
}

// ---------------------------------------------------------------------------
// Screens
// ---------------------------------------------------------------------------

class AdminProgramsScreen extends StatefulWidget {
  const AdminProgramsScreen({super.key});
  @override
  State<AdminProgramsScreen> createState() => _AdminProgramsScreenState();
}

class _AdminProgramsScreenState extends State<AdminProgramsScreen> {
  Future<void> _add() async {
    final id = await pushPage<String>(context, const ProgramEditScreen(null));
    if (id != null && mounted) toast(context, 'Program created.');
  }

  Future<void> _delete(AppStore st, J p) async {
    final n = st.enrolledIn(s(p['id']));
    if (n > 0) {
      toast(context, '$n student(s) are enrolled. Move them to another program or hide this program instead.', error: true);
      return;
    }
    if (!await cmsConfirm(context, 'Delete program?', 'Delete "${s(p['name'])}" and all its modules, videos, assignments and questions? This cannot be undone.')) return;
    if (!mounted) return;
    await cmsRun(context, () => st.removeProgram(s(p['id'])), ok: 'Program deleted.');
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final list = st.programs;
    return Scaffold(
      appBar: AppBar(title: const Text('Programs')),
      body: !st.can('programs')
          ? const Empty('You do not have access to programs.', icon: Icons.lock_outline)
          : Body(onRefresh: st.bootstrap, children: [
              Heading('Programs', sub: 'Unpublished programs are hidden from the site and students.', action: IconButton.filled(onPressed: _add, icon: const Icon(Icons.add), tooltip: 'Add program')),
              if (list.isEmpty) const Empty('No programs yet. Tap + to add one.', icon: Icons.school_outlined),
              for (final p in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FCard(
                    pad: 14,
                    onTap: () => pushPage(context, ProgramEditScreen(s(p['id']))),
                    child: Row(children: [
                      Container(width: 46, height: 46, alignment: Alignment.center, decoration: BoxDecoration(color: hexColor(s(p['color'])), borderRadius: BorderRadius.circular(14)), child: Text(s(p['icon']), style: const TextStyle(fontSize: 24))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(s(p['name']), style: const TextStyle(fontWeight: FontWeight.w800)),
                          const Gap(4),
                          Wrap(spacing: 6, runSpacing: 4, children: [
                            TagChip('${st.enrolledIn(s(p['id']))} enrolled', kind: 't'),
                            TagChip('${asList(p['modules']).length} modules'),
                            TagChip(p['published'] == false ? 'Hidden' : 'Published', kind: p['published'] == false ? 'r' : 'g'),
                          ]),
                        ]),
                      ),
                      Column(children: [
                        Switch(
                          value: p['published'] != false,
                          activeThumbColor: C.goldDark,
                          onChanged: (v) => cmsRun(context, () => st.setProgramPublished(s(p['id']), v), ok: v ? 'Published.' : 'Hidden.'),
                        ),
                        InkWell(onTap: () => _delete(st, p), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.delete_outline, size: 20, color: C.red))),
                      ]),
                    ]),
                  ),
                ),
            ]),
    );
  }
}

/// Edit one program, or create a new one when [programId] is null (pops with the new id).
class ProgramEditScreen extends StatefulWidget {
  const ProgramEditScreen(this.programId, {super.key});
  final String? programId;
  @override
  State<ProgramEditScreen> createState() => _ProgramEditScreenState();
}

class _ProgramEditScreenState extends State<ProgramEditScreen> {
  static const _listKeys = [
    ['skills', 'Key skills'],
    ['careers', 'Career opportunities'],
    ['topics', 'Topics covered'],
    ['outcomes', 'Learning outcomes'],
    ['assess', 'Assessment methodology'],
    ['eligibility', 'Eligibility'],
  ];
  final _t = <String, TextEditingController>{};
  bool published = true, busy = false, loaded = false;
  String mode = 'Hybrid';
  late J _p;

  TextEditingController _c(String k, [String v = '']) => _t.putIfAbsent(k, () => TextEditingController(text: v));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loaded) return;
    loaded = true;
    final st = context.read<AppStore>();
    final ex = widget.programId == null ? null : st.program(widget.programId!);
    _p = ex == null ? <String, dynamic>{} : deepCopy(ex);
    for (final k in ['name', 'icon', 'cat', 'mentor', 'partner', 'short', 'overview', 'live']) {
      _c(k, s(_p[k]).isEmpty ? (k == 'icon' ? '🎓' : k == 'cat' ? 'Technology' : k == 'partner' ? 'finsang' : '') : s(_p[k]));
    }
    _c('months', s(_p['months']).isEmpty ? '3' : s(_p['months']));
    _c('order', s(_p['order']).isEmpty ? '${st.programs.length}' : s(_p['order']));
    for (final k in _listKeys) {
      _c(k[0], asList(_p[k[0]]).isEmpty ? (_p[k[0]] as List? ?? const []).map((e) => s(e)).join('\n') : '');
    }
    published = _p['published'] != false;
    mode = s(_p['mode']).isEmpty ? 'Hybrid' : s(_p['mode']);
  }

  @override
  void dispose() {
    for (final c in _t.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final st = context.read<AppStore>();
    final name = _c('name').text.trim();
    if (name.isEmpty) return toast(context, 'Program name is required.', error: true);
    if (_c('short').text.trim().isEmpty) return toast(context, 'Add a short description.', error: true);
    final fields = <String, dynamic>{
      'name': name,
      'icon': _c('icon').text.trim().isEmpty ? '🎓' : _c('icon').text.trim(),
      'cat': _c('cat').text.trim(),
      'months': (int.tryParse(_c('months').text.trim()) ?? 3).clamp(1, 24),
      'mode': mode,
      'partner': _c('partner').text.trim().isEmpty ? 'finsang' : _c('partner').text.trim(),
      'mentor': _c('mentor').text.trim(),
      'short': _c('short').text,
      'overview': _c('overview').text,
      'live': _c('live').text,
      'order': int.tryParse(_c('order').text.trim()) ?? 0,
      'published': published,
      for (final k in _listKeys) k[0]: cmsLines(_c(k[0]).text),
    };
    setState(() => busy = true);
    String? newId;
    final ok = await cmsRun(context, () async {
      if (widget.programId == null) {
        newId = await st.createProgram(fields);
      } else {
        await st.updateProgramFields(widget.programId!, fields);
      }
    }, ok: widget.programId == null ? null : 'Program saved.');
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) Navigator.pop(context, newId ?? widget.programId);
  }

  Widget _tf(String k, String label, {int lines = 1, bool number = false, String? hint}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: _c(k),
          minLines: lines,
          maxLines: lines == 1 ? 1 : lines + 4,
          keyboardType: number ? TextInputType.number : (lines > 1 ? TextInputType.multiline : TextInputType.text),
          decoration: InputDecoration(labelText: label, helperText: hint, helperMaxLines: 2),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final isNew = widget.programId == null;
    final modes = {'Hybrid', 'Online', 'Offline', mode}.toList();
    return Scaffold(
      appBar: AppBar(title: Text(isNew ? 'Add program' : 'Edit program')),
      body: Body(children: [
        FCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              SizedBox(width: 90, child: _tf('icon', 'Icon')),
              const SizedBox(width: 12),
              Expanded(child: _tf('name', 'Name *')),
            ]),
            _tf('short', 'Short description *', lines: 2),
            Row(children: [
              Expanded(child: _tf('months', 'Months', number: true)),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DropdownButtonFormField<String>(isExpanded: true, 
                    initialValue: mode,
                    decoration: const InputDecoration(labelText: 'Mode'),
                    items: [for (final m in modes) DropdownMenuItem(value: m, child: Text(m))],
                    onChanged: (v) => setState(() => mode = v ?? mode),
                  ),
                ),
              ),
            ]),
            Row(children: [
              Expanded(child: _tf('cat', 'Category')),
              const SizedBox(width: 12),
              Expanded(child: _tf('partner', 'Partner id', hint: 'e.g. finsang')),
            ]),
            Row(children: [
              Expanded(child: _tf('mentor', 'Mentor')),
              const SizedBox(width: 12),
              SizedBox(width: 90, child: _tf('order', 'Order', number: true)),
            ]),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Published', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Hidden programs are not shown on the site or to students.'),
              value: published,
              activeThumbColor: C.goldDark,
              onChanged: (v) => setState(() => published = v),
            ),
          ]),
        ),
        const Gap(14),
        FCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _tf('overview', 'Overview', lines: 4),
            _tf('live', 'Live project description', lines: 3),
            for (final k in _listKeys) _tf(k[0], '${k[1]} (one per line)', lines: 3),
          ]),
        ),
        const Gap(16),
        GoldButton(text: isNew ? 'CREATE PROGRAM' : 'SAVE PROGRAM', icon: Icons.check, busy: busy, onTap: _save),
        if (isNew) const Padding(padding: EdgeInsets.only(top: 10), child: Text('A first empty module is added for you. Add lessons under Content.', textAlign: TextAlign.center, style: TextStyle(color: C.muted, fontSize: 12.5))),
      ]),
    );
  }
}
