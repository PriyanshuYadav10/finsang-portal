import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/files.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Network logic for the student admin screens (public so it can be tested without widgets).
extension StudentAdminOps on AppStore {
  /// Creates a student account and enrolment (POST /api/admin/students).
  Future<void> createStudent(J form) async {
    await adminCall('POST', '/api/admin/students', {
      'name': s(form['name']).trim(),
      'email': s(form['email']).trim().toLowerCase(),
      'program': s(form['program']),
      'password': s(form['password']),
      'city': s(form['city']).trim(),
      'college': s(form['college']).trim(),
      'phone': s(form['phone']).trim(),
      'feeStatus': s(form['feeStatus']).isEmpty ? 'Pending' : s(form['feeStatus']),
      'feeRef': s(form['feeRef']).trim(),
    });
  }

  /// Saves edited profile fields of a student through the normal sync (server whitelists the fields).
  Future<void> updateStudent(J student, J patch) => saveRecord('students', {...student, ...patch});

  Future<void> resetStudentPassword(String studentId, String password) => adminCall('PUT', '/api/admin/students/$studentId/account', {'password': password});

  Future<void> deleteStudent(String studentId) => adminCall('DELETE', '/api/admin/students/$studentId');

  /// Verify or reject a student's document ('Verified' | 'Rejected' | 'Pending review').
  Future<void> setDocumentStatus(J doc, String status, {String note = ''}) => saveRecord('documents', {...doc, 'status': status, 'note': note});
}

InputDecoration _dec(String label, {String? hint}) => InputDecoration(labelText: label, hintText: hint);

class StudentManageScreen extends StatefulWidget {
  const StudentManageScreen({super.key, required this.studentId});
  final String studentId;
  @override
  State<StudentManageScreen> createState() => _StudentManageScreenState();
}

class _StudentManageScreenState extends State<StudentManageScreen> {
  final name = TextEditingController(), phone = TextEditingController(), city = TextEditingController(), college = TextEditingController();
  final feeRef = TextEditingController(), attendance = TextEditingController(), progress = TextEditingController(), pw = TextEditingController();
  String status = 'Active', feeStatus = 'Pending', program = '';
  bool loaded = false, saving = false;

  J? _find(AppStore st) {
    for (final x in st.col('students')) {
      if (x['id'] == widget.studentId) return x;
    }
    return null;
  }

  void _load(J x) {
    name.text = s(x['name']);
    phone.text = s(x['phone']);
    city.text = s(x['city']);
    college.text = s(x['college']);
    feeRef.text = s(x['feeRef']);
    attendance.text = '${n(x['attendance'], 100)}';
    progress.text = '${n(x['progress'])}';
    status = ['Active', 'Suspended'].contains(x['status']) ? s(x['status']) : 'Active';
    feeStatus = x['feeStatus'] == 'Paid' ? 'Paid' : 'Pending';
    program = s(x['program']);
    loaded = true;
  }

  @override
  void dispose() {
    for (final c in [name, phone, city, college, feeRef, attendance, progress, pw]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(AppStore st, J x) async {
    if (name.text.trim().isEmpty) return toast(context, 'Name is required.', error: true);
    if (pw.text.isNotEmpty && pw.text.length < 8) return toast(context, 'The new password needs at least 8 characters.', error: true);
    setState(() => saving = true);
    try {
      await st.updateStudent(x, {
        'name': name.text.trim(), 'phone': phone.text.trim(), 'city': city.text.trim(), 'college': college.text.trim(), 'program': program,
        'status': status, 'feeStatus': feeStatus, 'feeRef': feeRef.text.trim(), 'attendance': n(attendance.text, 100).clamp(0, 100),
        if (x['dyn'] != true) 'progress': n(progress.text).clamp(0, 100),
      });
      if (pw.text.isNotEmpty) {
        await st.resetStudentPassword(s(x['id']), pw.text);
        pw.clear();
      }
      if (mounted) toast(context, 'Student updated.');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _delete(AppStore st, J x) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Delete ${s(x['name'])}?'),
        content: const Text('This deletes the student, their login and all their submissions, results, applications and documents. Issued certificates are kept. This cannot be undone.'),
        actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete', style: TextStyle(color: C.red)))],
      ),
    );
    if (ok != true) return;
    try {
      await st.deleteStudent(s(x['id']));
      if (!mounted) return;
      toast(context, 'Student deleted.');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  Future<void> _setDoc(AppStore st, J d, String status) async {
    var note = '';
    if (status == 'Rejected') {
      final c = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (dl) => AlertDialog(
          title: const Text('Reject document'),
          content: TextField(controller: c, decoration: _dec('Reason (the student will see this)')),
          actions: [TextButton(onPressed: () => Navigator.pop(dl, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(dl, true), child: const Text('Reject'))],
        ),
      );
      note = c.text.trim();
      c.dispose();
      if (ok != true) return;
    }
    try {
      await st.setDocumentStatus(d, status, note: note);
      if (mounted) toast(context, status == 'Verified' ? 'Document verified.' : 'Document rejected.');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final x = _find(st);
    if (x == null) {
      return Scaffold(appBar: AppBar(title: const Text('Student')), body: const Empty('Student not found.'));
    }
    if (!loaded) _load(x);
    final el = st.eligibility(x);
    final docs = st.col('documents').where((d) => d['email'] == x['email']).toList();
    final progs = st.programs;
    return Scaffold(
      appBar: AppBar(title: Text(s(x['name']))),
      body: Body(children: [
        FCard(
          accent: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s(x['name']), style: Theme.of(context).textTheme.titleLarge),
            Text('${s(x['id'])} · ${s(x['email'])}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
            const Gap(12),
            Row(children: [
              Expanded(child: _stat('${el.progress}%', 'Progress')),
              Expanded(child: _stat('${n(x['attendance'], 100)}%', 'Attendance')),
              Expanded(child: _stat('${el.score}%', 'Avg score')),
            ]),
            const Gap(10),
            Wrap(spacing: 8, children: [TagChip(el.ok ? 'Eligible for certificate' : 'Not yet eligible', kind: el.ok ? 'g' : 'a'), if (st.certOf(s(x['email'])) != null) TagChip('Certificate ${s(st.certOf(s(x['email']))!['id'])}', kind: 'g')]),
          ]),
        ),
        const Gap(14),
        Heading('Documents (${docs.length})'),
        if (docs.isEmpty) const FCard(child: Text('No documents uploaded yet.', style: TextStyle(color: C.muted))),
        for (final d in docs)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FCard(
              pad: 14,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(s(d['type']), style: const TextStyle(fontWeight: FontWeight.w800))),
                  TagChip(s(d['status']), kind: d['status'] == 'Verified' ? 'g' : d['status'] == 'Rejected' ? 'r' : 'a'),
                ]),
                Text('${s(d['title'])} · ${s(d['fileName'])} · ${fmtDate(s(d['date']))}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                if (s(d['note']).isNotEmpty) Text(s(d['note']), style: const TextStyle(color: C.red, fontSize: 12.5, fontStyle: FontStyle.italic)),
                const Gap(8),
                Row(children: [
                  if (s(d['fileId']).isNotEmpty) Expanded(child: OutlinedButton.icon(onPressed: () => openPortalFile(context, st, s(d['fileId']), s(d['fileName'])), icon: const Icon(Icons.open_in_new, size: 18), label: const Text('OPEN'))),
                  if (s(d['fileId']).isNotEmpty) const SizedBox(width: 8),
                  Expanded(child: FilledButton(onPressed: d['status'] == 'Verified' ? null : () => _setDoc(st, d, 'Verified'), child: const Text('VERIFY'))),
                  const SizedBox(width: 8),
                  Expanded(child: OutlinedButton(onPressed: () => _setDoc(st, d, 'Rejected'), child: const Text('REJECT'))),
                ]),
              ]),
            ),
          ),
        const Gap(14),
        const Heading('Profile & fees'),
        FCard(
          child: Column(children: [
            TextField(controller: name, decoration: _dec('Full name')),
            const Gap(12),
            TextField(controller: phone, keyboardType: TextInputType.phone, decoration: _dec('Phone')),
            const Gap(12),
            TextField(controller: city, decoration: _dec('City')),
            const Gap(12),
            TextField(controller: college, decoration: _dec('College')),
            const Gap(12),
            DropdownButtonFormField<String>(isExpanded: true, 
              initialValue: progs.any((p) => p['id'] == program) ? program : null,
              
              decoration: _dec('Assigned program'),
              items: [for (final p in progs) DropdownMenuItem(value: s(p['id']), child: Text(s(p['name']), overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() => program = v ?? program),
            ),
            const Gap(12),
            DropdownButtonFormField<String>(isExpanded: true, 
              initialValue: status,
              decoration: _dec('Account status'),
              items: const [DropdownMenuItem(value: 'Active', child: Text('Active')), DropdownMenuItem(value: 'Suspended', child: Text('Suspended'))],
              onChanged: (v) => setState(() => status = v ?? status),
            ),
            const Gap(12),
            DropdownButtonFormField<String>(isExpanded: true, 
              initialValue: feeStatus,
              decoration: _dec('Fee status'),
              items: const [DropdownMenuItem(value: 'Pending', child: Text('Pending')), DropdownMenuItem(value: 'Paid', child: Text('Paid'))],
              onChanged: (v) => setState(() => feeStatus = v ?? feeStatus),
            ),
            const Gap(12),
            TextField(controller: feeRef, decoration: _dec('Payment reference')),
            const Gap(12),
            TextField(controller: attendance, keyboardType: TextInputType.number, decoration: _dec('Attendance (%)')),
            if (x['dyn'] != true) ...[const Gap(12), TextField(controller: progress, keyboardType: TextInputType.number, decoration: _dec('Progress (%)'))] else
              const Padding(padding: EdgeInsets.only(top: 8), child: Align(alignment: Alignment.centerLeft, child: Text('Progress follows the lessons this student completes.', style: TextStyle(color: C.muted, fontSize: 12.5)))),
            const Gap(12),
            TextField(controller: pw, decoration: _dec('Reset password (optional, min 8)', hint: 'Leave blank to keep')),
            const Gap(16),
            SizedBox(width: double.infinity, child: GoldButton(text: 'SAVE CHANGES', busy: saving, onTap: () => _save(st, x))),
          ]),
        ),
        const Gap(14),
        OutlinedButton.icon(
          onPressed: () => _delete(st, x),
          icon: const Icon(Icons.delete_outline, color: C.red),
          label: const Text('DELETE STUDENT', style: TextStyle(color: C.red)),
        ),
      ]),
    );
  }

  Widget _stat(String v, String l) => Column(children: [Text(v, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)), Text(l, style: const TextStyle(color: C.muted, fontSize: 12))]);
}

class AddStudentScreen extends StatefulWidget {
  const AddStudentScreen({super.key});
  @override
  State<AddStudentScreen> createState() => _AddStudentScreenState();
}

class _AddStudentScreenState extends State<AddStudentScreen> {
  final name = TextEditingController(), email = TextEditingController(), password = TextEditingController(), city = TextEditingController();
  final college = TextEditingController(), phone = TextEditingController(), feeRef = TextEditingController();
  String? program;
  String feeStatus = 'Pending';
  bool busy = false;

  @override
  void dispose() {
    for (final c in [name, email, password, city, college, phone, feeRef]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _create(AppStore st) async {
    if (name.text.trim().isEmpty || !email.text.contains('@')) return toast(context, 'Enter a name and a valid email.', error: true);
    if (program == null) return toast(context, 'Choose a program.', error: true);
    if (password.text.length < 8) return toast(context, 'The password needs at least 8 characters.', error: true);
    setState(() => busy = true);
    try {
      await st.createStudent({
        'name': name.text, 'email': email.text, 'program': program, 'password': password.text, 'city': city.text, 'college': college.text,
        'phone': phone.text, 'feeStatus': feeStatus, 'feeRef': feeRef.text,
      });
      if (!mounted) return;
      toast(context, 'Student created. The welcome emails are queued.');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Add student')),
      body: Body(children: [
        FCard(
          child: Column(children: [
            TextField(controller: name, textCapitalization: TextCapitalization.words, decoration: _dec('Full name *')),
            const Gap(12),
            TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: _dec('Email *')),
            const Gap(12),
            DropdownButtonFormField<String>(isExpanded: true, 
              initialValue: program,
              
              decoration: _dec('Program *'),
              items: [for (final p in st.programs) DropdownMenuItem(value: s(p['id']), child: Text(s(p['name']), overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() => program = v),
            ),
            const Gap(12),
            TextField(controller: password, decoration: _dec('Password * (min 8)')),
            const Gap(12),
            TextField(controller: city, decoration: _dec('City')),
            const Gap(12),
            TextField(controller: college, decoration: _dec('College')),
            const Gap(12),
            TextField(controller: phone, keyboardType: TextInputType.phone, decoration: _dec('Phone')),
            const Gap(12),
            DropdownButtonFormField<String>(isExpanded: true, 
              initialValue: feeStatus,
              decoration: _dec('Fee status'),
              items: const [DropdownMenuItem(value: 'Pending', child: Text('Pending')), DropdownMenuItem(value: 'Paid', child: Text('Paid'))],
              onChanged: (v) => setState(() => feeStatus = v ?? feeStatus),
            ),
            const Gap(12),
            TextField(controller: feeRef, decoration: _dec('Payment reference')),
            const Gap(18),
            SizedBox(width: double.infinity, child: GoldButton(text: 'CREATE STUDENT', busy: busy, onTap: () => _create(st))),
          ]),
        ),
      ]),
    );
  }
}
