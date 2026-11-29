import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

const staffRoleLabels = {'admin': 'Admin', 'hr': 'HR', 'trainer': 'Teacher'};

/// Section keys and labels per role, as on the website (server/acl.js SECTIONS).
const staffSections = {
  'hr': [
    ['students', 'Students & applications'],
    ['programs', 'Programs & content'],
    ['assessments', 'Assessments & grading'],
    ['certificates', 'Certificates'],
    ['placement', 'Placement & employers'],
    ['announcements', 'Announcements'],
    ['inbox', 'Messages'],
    ['attendance', 'Attendance (check-ins)'],
    ['website', 'Website content'],
    ['reports', 'Reports & analytics'],
    ['settings', 'Settings (fee, criteria)'],
  ],
  'trainer': [
    ['students', 'My students'],
    ['content', 'Learning content'],
    ['assignments', 'Assignments & reviews'],
    ['assessments', 'Assessments'],
    ['attendance', 'Attendance'],
  ],
};
const staffDefaultPerms = {
  'hr': ['students', 'placement', 'announcements', 'inbox', 'attendance', 'reports'],
  'trainer': ['students', 'content', 'assignments', 'assessments', 'attendance'],
};

/// Sections a user can open (perms null means the role default).
List<String> staffAccessOf(J u) {
  final role = s(u['role']);
  if (role == 'admin') return ['*'];
  final p = u['perms'];
  if (p is List) return p.map((e) => s(e)).toList();
  return staffDefaultPerms[role] ?? const [];
}

extension StaffAdminApi on AppStore {
  /// Creates (id == null) or updates a staff account. Teachers get [programs]; admins get no perms.
  Future<void> saveStaffUser({
    int? id,
    required String name,
    String? email,
    required String role,
    String password = '',
    List<String> programs = const [],
    List<String>? perms,
    bool sendRole = true,
  }) async {
    final body = <String, dynamic>{'name': name.trim(), 'programs': programs};
    if (password.isNotEmpty) body['password'] = password;
    if (sendRole) body['role'] = role;
    if (role != 'admin' && perms != null) body['perms'] = perms;
    if (id == null) {
      await adminCall('POST', '/api/admin/users', {...body, 'email': (email ?? '').trim()});
    } else {
      await adminCall('PUT', '/api/admin/users/$id', body);
    }
  }

  Future<void> deleteStaffUser(int id) => adminCall('DELETE', '/api/admin/users/$id');
}

class AdminStaffScreen extends StatelessWidget {
  const AdminStaffScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    if (st.role != 'admin') {
      return Scaffold(appBar: AppBar(title: const Text('Staff & roles')), body: const Empty('Only admins can manage staff.', icon: Icons.lock_outline));
    }
    final users = st.col('users');
    int cnt(String r) => users.where((u) => u['role'] == r).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Staff & roles')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => pushPage(context, const StaffUserForm()),
        backgroundColor: C.gold,
        foregroundColor: C.ink,
        icon: const Icon(Icons.person_add_alt),
        label: const Text('ADD USER'),
      ),
      body: Body(onRefresh: st.bootstrap, children: [
        _RoleCard('Admin', '${cnt('admin')}', 'Full access. Manages staff, roles and every section.', Icons.shield_outlined),
        const Gap(10),
        _RoleCard('HR', '${cnt('hr')}', 'Admin console limited to the sections you tick.', Icons.badge_outlined),
        const Gap(10),
        _RoleCard('Teacher', '${cnt('trainer')}', 'Mentor panel for assigned programs.', Icons.school_outlined),
        const Heading('Accounts', sub: 'Tap an account to edit access, reset the password or delete it.'),
        if (users.isEmpty) const Empty('No staff accounts.', icon: Icons.people_outline),
        for (final u in users) _UserCard(u),
      ]),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard(this.title, this.count, this.desc, this.icon);
  final String title, count, desc;
  final IconData icon;
  @override
  Widget build(BuildContext context) => FCard(
        pad: 14,
        child: Row(children: [
          IconTile(icon),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
            Text(desc, style: const TextStyle(color: C.muted, fontSize: 12.5, height: 1.35)),
          ])),
          const SizedBox(width: 8),
          Text(count, style: Theme.of(context).textTheme.headlineSmall),
        ]),
      );
}

class _UserCard extends StatelessWidget {
  const _UserCard(this.u);
  final J u;
  @override
  Widget build(BuildContext context) {
    final st = context.read<AppStore>();
    final role = s(u['role']);
    final labels = {for (final e in staffSections[role] ?? const <List<String>>[]) e[0]: e[1]};
    final access = staffAccessOf(u);
    final progs = (u['programs'] as List? ?? const []).map((e) => s(e)).toList();
    final me = u['email'] == st.me?['email'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: FCard(
        pad: 14,
        onTap: () => pushPage(context, StaffUserForm(user: u)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(s(u['name']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5))),
            if (me) const Padding(padding: EdgeInsets.only(right: 6), child: TagChip('You', kind: 't')),
            TagChip(staffRoleLabels[role] ?? role, kind: role == 'admin' ? 'a' : role == 'hr' ? 't' : 'g'),
          ]),
          Text(s(u['email']), style: const TextStyle(color: C.muted, fontSize: 12.5)),
          const Gap(8),
          if (role == 'admin')
            const Text('Full access to everything', style: TextStyle(color: C.muted, fontSize: 12.5))
          else if (access.isEmpty)
            const Text('Overview only', style: TextStyle(color: C.muted, fontSize: 12.5))
          else
            Wrap(spacing: 6, runSpacing: 6, children: [for (final k in access) if (labels[k] != null) TagChip(labels[k]!)]),
          if (role == 'trainer') ...[
            const Gap(8),
            Text(progs.isEmpty ? 'No programs assigned' : progs.map(st.pname).join(', '), style: const TextStyle(fontSize: 12.5, color: C.muted)),
          ],
          if (s(u['created']).length >= 10) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Created ${fmtDate(s(u['created']))}', style: const TextStyle(color: C.muted, fontSize: 11.5))),
        ]),
      ),
    );
  }
}

/// Add or edit a staff account.
class StaffUserForm extends StatefulWidget {
  const StaffUserForm({super.key, this.user});
  final J? user;
  @override
  State<StaffUserForm> createState() => _StaffUserFormState();
}

class _StaffUserFormState extends State<StaffUserForm> {
  late final name = TextEditingController(text: s(widget.user?['name']));
  late final email = TextEditingController(text: s(widget.user?['email']));
  final password = TextEditingController();
  late String role = widget.user == null ? 'hr' : s(widget.user!['role']);
  late Set<String> perms = widget.user == null ? staffDefaultPerms['hr']!.toSet() : staffAccessOf(widget.user!).toSet();
  late Set<String> progs = (widget.user?['programs'] as List? ?? const []).map((e) => s(e)).toSet();
  bool busy = false;

  bool get editing => widget.user != null;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void _setRole(String r) {
    setState(() {
      role = r;
      perms = (editing && s(widget.user!['role']) == r ? staffAccessOf(widget.user!) : (staffDefaultPerms[r] ?? const <String>[])).toSet();
    });
  }

  Future<void> _save(AppStore st) async {
    if (name.text.trim().isEmpty) return toast(context, 'Enter a name.', error: true);
    if (!editing && !email.text.contains('@')) return toast(context, 'Enter a valid email.', error: true);
    if (password.text.isNotEmpty && password.text.length < 8) return toast(context, 'Password must be at least 8 characters.', error: true);
    if (!editing && password.text.isEmpty) return toast(context, 'Set a password (min 8 characters).', error: true);
    setState(() => busy = true);
    try {
      final isSelf = editing && widget.user!['email'] == st.me?['email'];
      await st.saveStaffUser(
        id: editing ? n(widget.user!['id']) : null,
        name: name.text,
        email: email.text,
        role: role,
        password: password.text,
        programs: role == 'trainer' ? progs.toList() : const [],
        perms: role == 'admin' ? null : (staffSections[role] ?? const <List<String>>[]).map((e) => e[0]).where(perms.contains).toList(),
        sendRole: !isSelf,
      );
      if (!mounted) return;
      toast(context, editing ? 'Account updated ✓' : 'Account created ✓');
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _delete(AppStore st) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Delete account?'),
        content: Text('${s(widget.user!['name'])} will no longer be able to log in.'),
        actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete'))],
      ),
    );
    if (ok != true) return;
    setState(() => busy = true);
    try {
      await st.deleteStaffUser(n(widget.user!['id']));
      if (!mounted) return;
      toast(context, 'Account deleted');
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final isSelf = editing && widget.user!['email'] == st.me?['email'];
    final secs = staffSections[role] ?? const <List<String>>[];
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit user' : 'Add user')),
      body: Body(children: [
        FCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Full name')),
            const Gap(12),
            TextField(controller: email, enabled: !editing, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
            const Gap(12),
            DropdownButtonFormField<String>(isExpanded: true, 
              initialValue: role,
              decoration: InputDecoration(labelText: 'Role', helperText: isSelf ? 'You cannot change your own role.' : null),
              items: [for (final e in staffRoleLabels.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
              onChanged: isSelf ? null : (v) => _setRole(v ?? role),
            ),
            const Gap(12),
            TextField(controller: password, obscureText: true, decoration: InputDecoration(labelText: editing ? 'Reset password (optional, min 8)' : 'Password (min 8)')),
          ]),
        ),
        const Gap(14),
        FCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: Text('Section access', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
              if (role != 'admin') ...[
                TextButton(onPressed: () => setState(() => perms = secs.map((e) => e[0]).toSet()), child: const Text('All')),
                TextButton(onPressed: () => setState(() => perms = {}), child: const Text('None')),
                TextButton(onPressed: () => setState(() => perms = (staffDefaultPerms[role] ?? const <String>[]).toSet()), child: const Text('Default')),
              ],
            ]),
            if (role == 'admin')
              const Text('Admins can open every section, including Staff & Roles.', style: TextStyle(color: C.muted, fontSize: 13))
            else ...[
              for (final e in secs)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: C.goldDark,
                  title: Text(e[1]),
                  value: perms.contains(e[0]),
                  onChanged: (v) => setState(() => v == true ? perms.add(e[0]) : perms.remove(e[0])),
                ),
              const Text('The Overview page is always available.', style: TextStyle(color: C.muted, fontSize: 12)),
            ],
          ]),
        ),
        if (role == 'trainer') ...[
          const Gap(14),
          FCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Assigned programs', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              for (final p in st.programs)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: C.goldDark,
                  title: Text(s(p['name'])),
                  value: progs.contains(s(p['id'])),
                  onChanged: (v) => setState(() => v == true ? progs.add(s(p['id'])) : progs.remove(s(p['id']))),
                ),
            ]),
          ),
        ],
        const Gap(16),
        GoldButton(text: editing ? 'SAVE CHANGES' : 'CREATE ACCOUNT', busy: busy, onTap: busy ? null : () => _save(st)),
        if (editing && !isSelf) ...[
          const Gap(10),
          OutlinedButton.icon(onPressed: busy ? null : () => _delete(st), icon: const Icon(Icons.delete_outline, color: C.red), label: const Text('DELETE ACCOUNT', style: TextStyle(color: C.red))),
        ],
      ]),
    );
  }
}
