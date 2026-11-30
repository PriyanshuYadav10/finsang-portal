import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/partner.dart';

/// Partners & industry collaborators, like the website's Partners page, with the partnership enquiry form.
class PartnersScreen extends StatelessWidget {
  const PartnersScreen({super.key, this.embedded = false});
  final bool embedded;
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final ps = st.partners;
    final lead = ps.isEmpty ? null : ps.first;
    final rest = ps.skip(1).toList();
    final names = rest.map((p) => s(p['short']).isEmpty ? s(p['name']) : s(p['short'])).toList();
    final body = Body(onRefresh: st.bootstrap, children: [
        FadeIn(
          child: FCard(
            dark: true,
            pad: 20,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const TagChip('PARTNERS & INDUSTRY COLLABORATORS', kind: 'a'),
              const Gap(12),
              Text('${ps.length} organizations, one program', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white, height: 1.2)),
              const Gap(8),
              if (lead != null)
                Text('${s(lead['short']).isEmpty ? s(lead['name']) : s(lead['short'])} leads the program${names.isEmpty ? '' : '; ${names.length > 1 ? '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}' : names.first} contribute practical industry expertise'}.',
                    style: const TextStyle(color: Color(0xFFD0CDC2), height: 1.5)),
            ]),
          ),
        ),
        const Gap(16),
        for (var i = 0; i < ps.length; i++) Padding(padding: const EdgeInsets.only(bottom: 14), child: FadeIn(index: i, child: PartnerCard(ps[i], featured: i == 0))),
        const Heading('Partner with us', sub: 'Colleges, training partners and employers'),
        const PartnerEnquiryForm(),
      ]);
    return embedded ? body : Scaffold(appBar: AppBar(title: const Text('Partners')), body: body);
  }
}

class PartnerEnquiryForm extends StatefulWidget {
  const PartnerEnquiryForm({super.key});
  @override
  State<PartnerEnquiryForm> createState() => _PartnerEnquiryFormState();
}

class _PartnerEnquiryFormState extends State<PartnerEnquiryForm> {
  final f = GlobalKey<FormState>();
  final c = {for (final k in ['org', 'sector', 'web', 'year', 'addr', 'city', 'state', 'reg', 'name', 'role', 'email', 'phone', 'message']) k: TextEditingController()};
  String? type, size;
  final collab = <String>{};
  bool busy = false, sent = false;

  static const types = ['College / University', 'Training institute', 'Company / Employer', 'Startup', 'NGO / Government body', 'Other'];
  static const sizes = ['1–10', '11–50', '51–200', '201–1000', '1000+'];
  static const ways = ['Hiring / placements', 'Run the program at our institute', 'Training or mentoring', 'Internships / live projects', 'Sponsorship / CSR', 'Other'];

  Widget _t(String k, String label, {bool req = false, TextInputType? type, int lines = 1, int? max}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c[k],
          keyboardType: type,
          maxLines: lines,
          maxLength: max,
          validator: req ? (v) => (v ?? '').trim().isEmpty ? 'Required' : null : null,
          decoration: InputDecoration(labelText: label + (req ? ' *' : ''), counterText: ''),
        ),
      );

  Future<void> _send() async {
    if (!f.currentState!.validate()) return;
    if (collab.isEmpty) {
      toast(context, 'Please choose at least one way to partner.', error: true);
      return;
    }
    if (!c['email']!.text.contains('@')) {
      toast(context, 'Enter a valid work email.', error: true);
      return;
    }
    String v(String k) => c[k]!.text.trim();
    final fields = [
      ['Organisation', v('org')], ['Type', type ?? ''], ['Sector', v('sector')], ['Website', v('web')], ['Established', v('year')], ['Address', v('addr')],
      ['City', v('city')], ['State', v('state')], ['Size', size ?? ''], ['GST / Reg. no.', v('reg')], ['Contact person', v('name')], ['Designation', v('role')], ['Phone', v('phone')], ['Wants to', collab.join(', ')],
    ];
    setState(() => busy = true);
    try {
      await context.read<AppStore>().api.post('/api/contact', {'kind': 'partner', 'name': v('name'), 'email': v('email'), 'fields': fields, 'message': v('message')});
      if (mounted) setState(() => sent = true);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (sent) {
      return const FCard(accent: true, child: Column(children: [Icon(Icons.check_circle_rounded, size: 52, color: C.green), Gap(8), Text('Enquiry sent', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)), Gap(4), Text('Thank you. Our team will contact you soon.', textAlign: TextAlign.center)]));
    }
    return FCard(
      accent: true,
      child: Form(
        key: f,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('ORGANISATION DETAILS', style: TextStyle(color: C.goldDark, fontWeight: FontWeight.w800, fontSize: 11.5, letterSpacing: 1.4)),
          const Gap(10),
          _t('org', 'Organisation name', req: true, max: 150),
          DropdownButtonFormField<String>(isExpanded: true, initialValue: type, decoration: const InputDecoration(labelText: 'Organisation type *'), items: [for (final t in types) DropdownMenuItem(value: t, child: Text(t))], onChanged: (x) => setState(() => type = x), validator: (x) => x == null ? 'Required' : null),
          const Gap(12),
          _t('sector', 'Industry / sector', max: 100),
          _t('web', 'Website', type: TextInputType.url, max: 150),
          _t('year', 'Year established', type: TextInputType.number, max: 4),
          _t('addr', 'Registered address', req: true, max: 250),
          Row(children: [Expanded(child: _t('city', 'City', req: true, max: 80)), const SizedBox(width: 10), Expanded(child: _t('state', 'State', req: true, max: 80))]),
          DropdownButtonFormField<String>(isExpanded: true, initialValue: size, decoration: const InputDecoration(labelText: 'Employees / students'), items: [for (final t in sizes) DropdownMenuItem(value: t, child: Text(t))], onChanged: (x) => setState(() => size = x)),
          const Gap(12),
          _t('reg', 'GST / registration no.', max: 40),
          const Gap(4),
          const Text('CONTACT PERSON', style: TextStyle(color: C.goldDark, fontWeight: FontWeight.w800, fontSize: 11.5, letterSpacing: 1.4)),
          const Gap(10),
          _t('name', 'Full name', req: true, max: 120),
          _t('role', 'Designation', req: true, max: 80),
          _t('email', 'Work email', req: true, type: TextInputType.emailAddress),
          _t('phone', 'Phone', req: true, type: TextInputType.phone, max: 30),
          const Text('HOW WOULD YOU LIKE TO PARTNER? *', style: TextStyle(color: C.goldDark, fontWeight: FontWeight.w800, fontSize: 11.5, letterSpacing: 1.4)),
          const Gap(6),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final w in ways)
              FilterChip(
                label: Text(w),
                selected: collab.contains(w),
                onSelected: (on) => setState(() => on ? collab.add(w) : collab.remove(w)),
                selectedColor: C.gold,
                checkmarkColor: C.ink,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
          ]),
          const Gap(12),
          _t('message', 'Tell us more', req: true, lines: 4, max: 1500),
          GoldButton(text: busy ? 'SENDING…' : 'SEND ENQUIRY', icon: Icons.send_rounded, busy: busy, onTap: busy ? null : _send),
        ]),
      ),
    );
  }
}
