import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

const kQualifications = ['12th Pass', 'Diploma', 'B.Tech / B.E.', 'BCA / MCA', 'B.Com / M.Com', 'BBA / MBA', 'BA / MA', 'B.Sc / M.Sc', 'Other'];

class ApplyScreen extends StatefulWidget {
  const ApplyScreen({super.key, this.program, this.standalone = false, this.phone});
  final String? program;
  final String? phone;
  final bool standalone;
  @override
  State<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends State<ApplyScreen> {
  final f = GlobalKey<FormState>();
  final name = TextEditingController(), email = TextEditingController(), phone = TextEditingController(), city = TextEditingController();
  final college = TextEditingController(), year = TextEditingController(), pass = TextEditingController(), info = TextEditingController();
  String? qual, program;
  PlatformFile? resume;
  bool busy = false, agree = false;
  String? doneId;

  @override
  void initState() {
    super.initState();
    program = widget.program;
    if ((widget.phone ?? '').isNotEmpty) phone.text = widget.phone!;
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  Future<void> _pick() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf', 'doc', 'docx'], withData: true);
    if (r != null && r.files.isNotEmpty) setState(() => resume = r.files.first);
  }

  Future<void> _submit() async {
    if (!f.currentState!.validate()) return;
    if (!agree) {
      toast(context, 'Please agree to the terms to continue.', error: true);
      return;
    }
    final st = context.read<AppStore>();
    setState(() => busy = true);
    try {
      String resumeId = '';
      if (resume != null && resume!.bytes != null) {
        final up = await st.api.upload(resume!.bytes!, resume!.name, 'resume');
        resumeId = s(up['id']);
      }
      final id = await st.apply({
        'name': name.text.trim(), 'email': email.text.trim(), 'phone': phone.text.trim(), 'city': city.text.trim(), 'college': college.text.trim(),
        'qualification': qual, 'year': year.text.trim(), 'program': program, 'password': pass.text, 'info': info.text.trim(), if (resumeId.isNotEmpty) 'resumeId': resumeId,
      });
      if (mounted) setState(() => doneId = id);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _field(String label, TextEditingController c, {TextInputType? type, bool pw = false, int lines = 1, String? Function(String?)? v, int? max}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: pw ? PwField(controller: c, label: label, validator: v ?? _req) : TextFormField(controller: c, keyboardType: type, obscureText: false, maxLines: lines, maxLength: max, validator: v ?? _req, decoration: InputDecoration(labelText: label, counterText: '')),
      );

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final body = doneId != null
        ? Body(children: [
            FCard(
              accent: true,
              child: Column(children: [
                const PopIn(child: Icon(Icons.check_circle, size: 56, color: C.green)),
                const Gap(10),
                Text('Application received', style: Theme.of(context).textTheme.headlineSmall),
                const Gap(8),
                const Text('Your application ID', style: TextStyle(color: C.muted)),
                SelectableText(doneId!, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 1)),
                const Gap(10),
                const Text('Save this ID. Use it with your email under More → Track application. Dashboard access is enabled after the team approves your application.', textAlign: TextAlign.center, style: TextStyle(color: C.muted, height: 1.45)),
              ]),
            ),
          ])
        : Body(children: [
            Text('Apply for the 360° Career Program', style: Theme.of(context).textTheme.headlineSmall),
            const Gap(6),
            Text('One-time fee ${st.rupees(st.fee)} · all 5+ tracks · payable after your application is approved.', style: const TextStyle(color: C.muted, height: 1.4)),
            const Gap(18),
            Form(
              key: f,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _field('Full name *', name, max: 120),
                _field('Email *', email, type: TextInputType.emailAddress, v: (v) => (v ?? '').contains('@') ? null : 'Enter a valid email'),
                _field('Mobile number *', phone, type: TextInputType.phone, v: (v) => RegExp(r'^[0-9+\- ]{10,15}$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid mobile number'),
                _field('City *', city, max: 80),
                DropdownButtonFormField<String>(isExpanded: true, 
                  initialValue: qual,
                  decoration: const InputDecoration(labelText: 'Qualification *'),
                  items: [for (final q in kQualifications) DropdownMenuItem(value: q, child: Text(q))],
                  onChanged: (v) => setState(() => qual = v),
                  validator: (v) => v == null ? 'Required' : null,
                ),
                const Gap(12),
                _field(qual == '12th Pass' ? 'School *' : 'College / university *', college, max: 160),
                _field('Passing year *', year, type: TextInputType.number, v: (v) => RegExp(r'^(19|20)\d{2}$').hasMatch((v ?? '').trim()) ? null : 'Enter a 4-digit year', max: 4),
                DropdownButtonFormField<String>(isExpanded: true, 
                  initialValue: program,
                  
                  decoration: const InputDecoration(labelText: 'Preferred focus track *'),
                  items: [for (final p in st.programs) DropdownMenuItem(value: s(p['id']), child: Text(s(p['name']), overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => setState(() => program = v),
                  validator: (v) => v == null ? 'Required' : null,
                ),
                const Gap(12),
                _field('Create a password (min 8) *', pass, pw: true, v: (v) => (v ?? '').length >= 8 ? null : 'At least 8 characters'),
                _field('Anything else we should know? (optional)', info, lines: 3, v: (_) => null, max: 1500),
                OutlinedButton.icon(onPressed: _pick, icon: const Icon(Icons.attach_file), label: Text(resume == null ? 'Attach resume (optional)' : resume!.name, overflow: TextOverflow.ellipsis)),
                const Gap(8),
                CheckboxListTile(
                  value: agree,
                  onChanged: (v) => setState(() => agree = v ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  activeColor: C.goldDark,
                  title: const Text('I agree to the terms and the privacy policy, and to be contacted about my application.', style: TextStyle(fontSize: 13)),
                ),
                const Gap(10),
                SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : _submit, child: Text(busy ? 'SUBMITTING…' : 'SUBMIT APPLICATION'))),
              ]),
            ),
          ]);
    return widget.standalone ? Scaffold(appBar: AppBar(title: const Text('Apply')), body: body) : body;
  }
}
