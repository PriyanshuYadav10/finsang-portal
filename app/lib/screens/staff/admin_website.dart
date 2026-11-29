import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'admin_programs.dart' show CmsField, cmsAsk, cmsConfirm, cmsLines, cmsRun;

// ---------------------------------------------------------------------------
// Logo encoding: decode, downscale to max 320px, PNG, data URL
// ---------------------------------------------------------------------------

const logoMaxChars = 150000;

class EncodedLogo {
  EncodedLogo(this.dataUrl, this.wide);
  final String dataUrl;
  final bool wide;
}

Future<EncodedLogo> encodeLogo(Uint8List bytes) async {
  try {
    final c0 = await ui.instantiateImageCodec(bytes);
    final f0 = await c0.getNextFrame();
    final w = f0.image.width, h = f0.image.height;
    f0.image.dispose();
    c0.dispose();
    final k = math.min(1.0, 320 / math.max(w, h));
    final tw = math.max(1, (w * k).round()), th = math.max(1, (h * k).round());
    final c = await ui.instantiateImageCodec(bytes, targetWidth: tw, targetHeight: th);
    final f = await c.getNextFrame();
    final data = await f.image.toByteData(format: ui.ImageByteFormat.png);
    f.image.dispose();
    c.dispose();
    if (data == null) throw ApiException('Could not read that image.');
    final url = 'data:image/png;base64,${base64Encode(data.buffer.asUint8List())}';
    if (url.length > logoMaxChars) throw ApiException('That image is too detailed. Use a simpler or smaller logo.');
    return EncodedLogo(url, w / h > 2);
  } on ApiException {
    rethrow;
  } catch (_) {
    throw ApiException('Could not read that image.');
  }
}

// ---------------------------------------------------------------------------
// Store-level website operations (testable without widgets)
// ---------------------------------------------------------------------------

extension WebsiteAdmin on AppStore {
  /// Saves the WHOLE content object: the current content with [sections] replaced.
  Future<void> saveContentSections(J sections) => saveSettings(content: {...content, ...sections});

  Future<void> saveOfferBar(bool enabled, String text, String cta) => saveContentSections({
        'announcement': {'enabled': enabled, 'text': text.trim(), 'cta': cta.trim()}
      });

  Future<void> saveHero(String eyebrow, String title, String highlight, String lead) async {
    if (title.trim().isEmpty) throw ApiException('The hero needs a headline.');
    await saveContentSections({
      'hero': {'eyebrow': eyebrow.trim(), 'title': title.trim(), 'highlight': highlight.trim(), 'lead': lead.trim()}
    });
  }

  /// Same rules as the website: unique ids of 2-30 letters/numbers/dashes, and the organiser 'finsang' must stay.
  Future<void> savePartners(List<J> partners) async {
    if (partners.isEmpty) throw ApiException('Add at least one partner.');
    if (partners.length > 8) throw ApiException('You can list up to 8 partners.');
    final ids = partners.map((p) => s(p['id']).trim().toLowerCase()).toList();
    if (ids.any((i) => !RegExp(r'^[a-z0-9-]{2,30}$').hasMatch(i)) || ids.toSet().length != ids.length) {
      throw ApiException('Each partner needs a unique ID (2–30 letters, numbers or dashes).');
    }
    if (!ids.contains('finsang')) throw ApiException('The organizer partner (ID "finsang") must stay.');
    for (final p in partners) {
      if (s(p['name']).trim().isEmpty) throw ApiException('Every partner needs an organization name.');
    }
    await saveContentSections({
      'partners': [
        for (final p in partners)
          {
            'id': s(p['id']).trim().toLowerCase(), 'name': s(p['name']).trim(), 'short': s(p['short']).trim(), 'mono': s(p['mono']).trim(),
            'color': RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(s(p['color'])) ? s(p['color']) : '#9a7a2e',
            'role': s(p['role']).trim(), 'web': s(p['web']).trim(), 'logo': s(p['logo']), 'wide': p['wide'] == true,
            'desc': s(p['desc']).trim(), 'contrib': p['contrib'] is List ? p['contrib'] : cmsLines(s(p['contrib'])),
          }
      ]
    });
  }

  /// Keeps only stories with a name and a quote (max 12), like the website.
  Future<void> saveStories(List<J> stories) async {
    final keep = stories.where((x) => s(x['name']).trim().isNotEmpty && s(x['quote']).trim().isNotEmpty).toList();
    if (keep.length > 12) throw ApiException('You can show up to 12 stories.');
    await saveContentSections({
      'stories': [
        for (final x in keep) {'name': s(x['name']).trim(), 'city': s(x['city']).trim(), 'track': s(x['track']).trim(), 'role': s(x['role']).trim(), 'quote': s(x['quote']).trim()}
      ]
    });
  }

  Future<void> saveFaqs(List<J> faqs) => saveContentSections({
        'faqs': [for (final f in faqs) if (s(f['q']).trim().isNotEmpty) [s(f['q']).trim(), s(f['a']).trim()]]
      });

  /// Site email/phone/address (settings.site, sent in full) plus the contact page text.
  Future<void> saveContact({required String email, required String phone, required String address, String sub = '', String hours = '', String note = ''}) =>
      saveSettings(site: {...site, 'email': email.trim(), 'phone': phone.trim(), 'address': address.trim()}, content: {
        ...content,
        'contact': {'sub': sub.trim(), 'hours': hours.trim(), 'note': note.trim()}
      });

  Future<void> saveFooter(String about) => saveContentSections({
        'footer': {'about': about.trim()}
      });
}

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

class AdminWebsiteScreen extends StatelessWidget {
  const AdminWebsiteScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final c = st.content;
    J sec(String k) => c[k] is Map ? Map<String, dynamic>.from(c[k] as Map) : {};
    final ann = sec('announcement'), hero = sec('hero'), contact = sec('contact'), footer = sec('footer'), site = st.site;
    final partners = asList(c['partners']);
    return Scaffold(
      appBar: AppBar(title: const Text('Website content')),
      body: !st.can('website')
          ? const Empty('You do not have access to website content.', icon: Icons.lock_outline)
          : Body(onRefresh: st.bootstrap, children: [
              const Heading('Website content', sub: 'Changes go live immediately for all visitors after you save.'),
              _Section(
                icon: Icons.campaign_outlined,
                title: 'Offer bar',
                sub: ann['enabled'] == false ? 'Hidden' : 'Banner at the top of the site',
                child: _FormSection(
                  toggleLabel: 'Show the banner at the top of the site',
                  toggleInit: ann['enabled'] != false,
                  fields: [CmsField('text', 'Text', init: s(ann['text']), max: 200), CmsField('cta', 'Button text (empty for no button)', init: s(ann['cta']), max: 40)],
                  onSave: (v, on) => st.saveOfferBar(on, v['text']!, v['cta']!),
                ),
              ),
              _Section(
                icon: Icons.flag_outlined,
                title: 'Hero text',
                sub: 'Headline on the home page',
                child: _FormSection(
                  note: 'Until you save this, the site shows its built-in headline.',
                  fields: [
                    CmsField('eyebrow', 'Small label above the headline', init: s(hero['eyebrow']), max: 120),
                    CmsField('title', 'Headline', init: s(hero['title']), max: 120),
                    CmsField('highlight', 'Highlighted line (gold)', init: s(hero['highlight']), max: 80),
                    CmsField('lead', 'Intro paragraph', init: s(hero['lead']), lines: 3, max: 600),
                  ],
                  onSave: (v, _) => st.saveHero(v['eyebrow']!, v['title']!, v['highlight']!, v['lead']!),
                ),
              ),
              _Section(
                icon: Icons.handshake_outlined,
                title: 'Partners',
                sub: '${partners.length} listed',
                child: _Repeater(
                  key: ValueKey('partners${partners.length}'),
                  initial: partners.isEmpty
                      ? [
                          {'id': 'finsang', 'name': 'Finsang 360°', 'short': 'Finsang', 'mono': 'F', 'color': '#9a7a2e', 'role': 'Organizer', 'web': '', 'logo': '', 'wide': false, 'desc': '', 'contrib': <String>[]}
                        ]
                      : partners,
                  max: 8,
                  addLabel: 'Add partner',
                  titleOf: (p) => s(p['name']).isEmpty ? s(p['id']) : s(p['name']),
                  subOf: (p) => '${s(p['id'])}${s(p['role']).isEmpty ? '' : ' · ${s(p['role'])}'}',
                  leadingOf: (p) => _PartnerThumb(p),
                  canDelete: (p) => s(p['id']) != 'finsang',
                  editor: (ctx, p) => pushPage<J>(ctx, PartnerEditPage(p)),
                  onSave: st.savePartners,
                ),
              ),
              _Section(
                icon: Icons.format_quote,
                title: 'Student stories',
                sub: '${asList(c['stories']).length} of 12',
                child: _Repeater(
                  key: ValueKey('stories${asList(c['stories']).length}'),
                  initial: asList(c['stories']),
                  max: 12,
                  addLabel: 'Add story',
                  note: 'Only use stories students have agreed to share. The slider appears on the home page once you add one.',
                  titleOf: (x) => s(x['name']),
                  subOf: (x) => [s(x['track']), s(x['city'])].where((e) => e.isNotEmpty).join(' · '),
                  fields: (x) => [
                    CmsField('name', 'Student name', init: s(x?['name']), max: 80),
                    CmsField('city', 'City', init: s(x?['city']), max: 60),
                    CmsField('track', 'Track (e.g. Digital Marketing)', init: s(x?['track']), max: 80),
                    CmsField('role', 'Outcome / role', init: s(x?['role']), max: 100),
                    CmsField('quote', 'Their story, in their words', init: s(x?['quote']), lines: 3, max: 400),
                  ],
                  validate: (r) => r['name']!.trim().isEmpty || r['quote']!.trim().isEmpty ? 'A story needs a name and the story text.' : null,
                  onSave: st.saveStories,
                ),
              ),
              _Section(
                icon: Icons.quiz_outlined,
                title: 'FAQs',
                sub: '${(c['faqs'] as List? ?? const []).length} questions',
                child: _Repeater(
                  key: ValueKey('faqs${(c['faqs'] as List? ?? const []).length}'),
                  initial: [for (final f in (c['faqs'] as List? ?? const [])) if (f is List && f.isNotEmpty) {'q': s(f[0]), 'a': f.length > 1 ? s(f[1]) : ''}],
                  max: 40,
                  addLabel: 'Add question',
                  titleOf: (x) => s(x['q']),
                  subOf: (x) => s(x['a']),
                  fields: (x) => [CmsField('q', 'Question', init: s(x?['q']), lines: 2, max: 300), CmsField('a', 'Answer', init: s(x?['a']), lines: 4, max: 1500)],
                  validate: (r) => r['q']!.trim().isEmpty ? 'Write the question.' : null,
                  onSave: st.saveFaqs,
                ),
              ),
              _Section(
                icon: Icons.contact_phone_outlined,
                title: 'Contact',
                sub: s(site['email']),
                child: _FormSection(
                  fields: [
                    CmsField('email', 'Contact email', init: s(site['email'])),
                    CmsField('phone', 'Phone / WhatsApp', init: s(site['phone']), max: 60, hint: 'A real number here turns on the WhatsApp button.'),
                    CmsField('address', 'Address', init: s(site['address']), lines: 2, max: 400),
                    CmsField('sub', 'Contact page subtitle', init: s(contact['sub']), max: 240),
                    CmsField('hours', 'Response time / office hours (empty hides the row)', init: s(contact['hours']), max: 120),
                    CmsField('note', 'Call-back card text', init: s(contact['note']), max: 240),
                  ],
                  onSave: (v, _) => st.saveContact(email: v['email']!, phone: v['phone']!, address: v['address']!, sub: v['sub']!, hours: v['hours']!, note: v['note']!),
                ),
              ),
              _Section(
                icon: Icons.short_text,
                title: 'Footer text',
                sub: 'Shown under the logo',
                child: _FormSection(
                  fields: [CmsField('about', 'Footer description', init: s(footer['about']), lines: 3, max: 320)],
                  onSave: (v, _) => st.saveFooter(v['about']!),
                ),
              ),
            ]),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.sub, required this.child});
  final IconData icon;
  final String title, sub;
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: FCard(
          pad: 4,
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 12),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              leading: IconTile(icon, size: 40),
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: sub.isEmpty ? null : Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 12.5)),
              children: [child],
            ),
          ),
        ),
      );
}

/// A set of text fields with one Save button and an optional on/off switch.
class _FormSection extends StatefulWidget {
  const _FormSection({required this.fields, required this.onSave, this.toggleLabel, this.toggleInit = true, this.note});
  final List<CmsField> fields;
  final Future<void> Function(Map<String, String> values, bool on) onSave;
  final String? toggleLabel, note;
  final bool toggleInit;
  @override
  State<_FormSection> createState() => _FormSectionState();
}

class _FormSectionState extends State<_FormSection> {
  late final ctl = {for (final f in widget.fields) f.key: TextEditingController(text: f.init)};
  late bool on = widget.toggleInit;
  bool busy = false;

  @override
  void dispose() {
    for (final c in ctl.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => busy = true);
    await cmsRun(context, () => widget.onSave({for (final e in ctl.entries) e.key: e.value.text}, on), ok: 'Saved. The website is updated.');
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (widget.note != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(widget.note!, style: const TextStyle(color: C.muted, fontSize: 12.5))),
        if (widget.toggleLabel != null) SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(widget.toggleLabel!), value: on, activeThumbColor: C.goldDark, onChanged: (v) => setState(() => on = v)),
        for (final f in widget.fields)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              controller: ctl[f.key],
              minLines: f.lines,
              maxLines: f.lines == 1 ? 1 : f.lines + 3,
              maxLength: f.max,
              decoration: InputDecoration(labelText: f.label, helperText: f.hint, helperMaxLines: 2, counterText: ''),
            ),
          ),
        GoldButton(text: 'SAVE CHANGES', icon: Icons.check, busy: busy, onTap: _save),
      ]);
}

/// A list of items edited locally (add, edit, reorder, delete) and saved in one go.
class _Repeater extends StatefulWidget {
  const _Repeater({
    super.key,
    required this.initial,
    required this.max,
    required this.addLabel,
    required this.titleOf,
    required this.subOf,
    required this.onSave,
    this.fields,
    this.validate,
    this.editor,
    this.canDelete,
    this.leadingOf,
    this.note,
  });
  final List<J> initial;
  final int max;
  final String addLabel;
  final String? note;
  final String Function(J) titleOf, subOf;
  final List<CmsField> Function(J? item)? fields;
  final String? Function(Map<String, String>)? validate;
  final Future<J?> Function(BuildContext, J?)? editor;
  final bool Function(J)? canDelete;
  final Widget Function(J)? leadingOf;
  final Future<void> Function(List<J>) onSave;
  @override
  State<_Repeater> createState() => _RepeaterState();
}

class _RepeaterState extends State<_Repeater> {
  late List<J> items = widget.initial.map((e) => Map<String, dynamic>.from(e)).toList();
  bool busy = false;

  Future<J?> _edit(J? item) async {
    if (widget.editor != null) return widget.editor!(context, item);
    final r = await cmsAsk(context, item == null ? widget.addLabel : 'Edit', widget.fields!(item));
    if (r == null) return null;
    final err = widget.validate?.call(r);
    if (err != null) {
      if (mounted) toast(context, err, error: true);
      return null;
    }
    return {...?item, ...r};
  }

  Future<void> _upsert(int? i) async {
    final r = await _edit(i == null ? null : items[i]);
    if (r == null || !mounted) return;
    setState(() => i == null ? items.add(r) : items[i] = r);
  }

  Future<void> _save() async {
    setState(() => busy = true);
    await cmsRun(context, () => widget.onSave(items), ok: 'Saved. The website is updated.');
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (widget.note != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(widget.note!, style: const TextStyle(color: C.muted, fontSize: 12.5, height: 1.4))),
        if (items.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('Nothing here yet.', style: TextStyle(color: C.muted))),
        for (var i = 0; i < items.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(10, 8, 2, 8),
            decoration: BoxDecoration(color: C.cream, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              if (widget.leadingOf != null) Padding(padding: const EdgeInsets.only(right: 10), child: widget.leadingOf!(items[i])),
              Expanded(
                child: InkWell(
                  onTap: () => _upsert(i),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.titleOf(items[i]), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (widget.subOf(items[i]).isNotEmpty) Text(widget.subOf(items[i]), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 12)),
                  ]),
                ),
              ),
              Column(mainAxisSize: MainAxisSize.min, children: [
                InkWell(
                  onTap: i == 0 ? null : () => setState(() => items.insert(i - 1, items.removeAt(i))),
                  child: Icon(Icons.keyboard_arrow_up, size: 22, color: i == 0 ? C.line : C.muted),
                ),
                InkWell(
                  onTap: i == items.length - 1 ? null : () => setState(() => items.insert(i + 1, items.removeAt(i))),
                  child: Icon(Icons.keyboard_arrow_down, size: 22, color: i == items.length - 1 ? C.line : C.muted),
                ),
              ]),
              IconButton(visualDensity: VisualDensity.compact, onPressed: () => _upsert(i), icon: const Icon(Icons.edit_outlined, size: 20)),
              if (widget.canDelete?.call(items[i]) ?? true)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline, size: 20, color: C.red),
                  onPressed: () async {
                    if (await cmsConfirm(context, 'Remove this item?', widget.titleOf(items[i]), yes: 'Remove') && mounted) setState(() => items.removeAt(i));
                  },
                ),
            ]),
          ),
        const Gap(4),
        Row(children: [
          OutlinedButton.icon(
            onPressed: items.length >= widget.max ? null : () => _upsert(null),
            icon: const Icon(Icons.add, size: 18),
            label: Text(items.length >= widget.max ? 'Limit of ${widget.max} reached' : widget.addLabel),
          ),
        ]),
        const Gap(14),
        GoldButton(text: 'SAVE CHANGES', icon: Icons.check, busy: busy, onTap: _save),
      ]);
}

class _PartnerThumb extends StatelessWidget {
  const _PartnerThumb(this.p);
  final J p;
  @override
  Widget build(BuildContext context) {
    final logo = s(p['logo']);
    Widget inner;
    if (logo.startsWith('data:image')) {
      try {
        inner = Image.memory(base64Decode(logo.substring(logo.indexOf(',') + 1)), fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.business, color: C.muted));
      } catch (_) {
        inner = const Icon(Icons.business, color: C.muted);
      }
    } else {
      inner = Text(s(p['mono']).isEmpty ? '?' : s(p['mono']), style: TextStyle(fontWeight: FontWeight.w900, color: hexColor(s(p['color']), C.goldDark)));
    }
    return Container(width: 44, height: 44, padding: const EdgeInsets.all(5), alignment: Alignment.center, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line)), child: inner);
  }
}

/// Edits one partner (pops with the new partner map). The id of an existing partner is read-only.
class PartnerEditPage extends StatefulWidget {
  const PartnerEditPage(this.partner, {super.key});
  final J? partner;
  @override
  State<PartnerEditPage> createState() => _PartnerEditPageState();
}

class _PartnerEditPageState extends State<PartnerEditPage> {
  static const _keys = ['id', 'name', 'short', 'mono', 'color', 'role', 'web', 'desc'];
  late final ctl = {for (final k in _keys) k: TextEditingController(text: s(widget.partner?[k]).isEmpty && k == 'color' ? '#9a7a2e' : s(widget.partner?[k]))};
  late final contrib = TextEditingController(text: (widget.partner?['contrib'] as List? ?? const []).map((e) => s(e)).join('\n'));
  late String logo = s(widget.partner?['logo']);
  late bool wide = widget.partner?['wide'] == true;
  bool picking = false;

  @override
  void dispose() {
    for (final c in ctl.values) {
      c.dispose();
    }
    contrib.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    setState(() => picking = true);
    try {
      final r = await FilePicker.platform.pickFiles(withData: true, type: FileType.image);
      final bytes = r?.files.first.bytes;
      if (bytes == null) return;
      final e = await encodeLogo(bytes);
      if (!mounted) return;
      setState(() {
        logo = e.dataUrl;
        wide = e.wide;
      });
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } catch (_) {
      if (mounted) toast(context, 'Could not read that image.', error: true);
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  void _done() {
    final id = ctl['id']!.text.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9-]{2,30}$').hasMatch(id)) return toast(context, 'ID must be 2–30 letters, numbers or dashes.', error: true);
    if (ctl['name']!.text.trim().isEmpty) return toast(context, 'Organization name is required.', error: true);
    final color = RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(ctl['color']!.text.trim()) ? ctl['color']!.text.trim() : '#9a7a2e';
    Navigator.pop<J>(context, {
      for (final k in _keys) k: ctl[k]!.text.trim(),
      'id': id,
      'color': color,
      'logo': logo,
      'wide': wide,
      'contrib': cmsLines(contrib.text),
    });
  }

  Widget _tf(String k, String label, {int lines = 1, int? max, String? hint, bool readOnly = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: ctl[k],
          readOnly: readOnly,
          minLines: lines,
          maxLines: lines == 1 ? 1 : lines + 3,
          maxLength: max,
          onChanged: k == 'color' ? (_) => setState(() {}) : null,
          decoration: InputDecoration(labelText: label, helperText: hint, counterText: ''),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final existing = widget.partner != null;
    return Scaffold(
      appBar: AppBar(title: Text(existing ? 'Edit partner' : 'Add partner')),
      body: Body(children: [
        FCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _tf('id', 'ID (letters, numbers, dashes)', max: 30, readOnly: existing),
            _tf('name', 'Organization name', max: 120),
            Row(children: [
              Expanded(child: _tf('short', 'Short name', max: 40)),
              const SizedBox(width: 10),
              SizedBox(width: 90, child: _tf('mono', 'Monogram', max: 4)),
            ]),
            Row(children: [
              Expanded(child: _tf('color', 'Brand colour (#rrggbb)', max: 7)),
              const SizedBox(width: 10),
              Container(width: 44, height: 44, margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: hexColor(ctl['color']!.text, C.goldDark), borderRadius: BorderRadius.circular(12))),
            ]),
            const Text('Company logo', style: TextStyle(fontWeight: FontWeight.w700)),
            const Gap(8),
            Row(children: [
              _PartnerThumb({'logo': logo, 'mono': ctl['mono']!.text, 'color': ctl['color']!.text}),
              const SizedBox(width: 12),
              OutlinedButton.icon(onPressed: picking ? null : _pickLogo, icon: const Icon(Icons.image_outlined, size: 18), label: Text(picking ? 'Reading…' : 'Upload logo')),
              const SizedBox(width: 8),
              TextButton(onPressed: logo.isEmpty ? null : () => setState(() { logo = ''; wide = false; }), child: const Text('Remove')),
            ]),
            const Padding(padding: EdgeInsets.only(top: 6, bottom: 14), child: Text('PNG or JPG from your gallery or files. It is resized automatically. Without a logo the monogram is shown.', style: TextStyle(color: C.muted, fontSize: 12))),
            _tf('role', 'Role', max: 80),
            _tf('web', 'Website', max: 200, hint: 'e.g. https://example.com'),
            _tf('desc', 'Description', lines: 3, max: 500),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(controller: contrib, minLines: 3, maxLines: 7, decoration: const InputDecoration(labelText: 'What they contribute (one per line)')),
            ),
          ]),
        ),
        const Gap(14),
        GoldButton(text: 'DONE', icon: Icons.check, onTap: _done),
        const Padding(padding: EdgeInsets.only(top: 10), child: Text('Tap "Save changes" on the Partners section to publish.', textAlign: TextAlign.center, style: TextStyle(color: C.muted, fontSize: 12.5))),
      ]),
    );
  }
}
