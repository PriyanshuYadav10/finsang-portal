import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../student/student_more.dart' show AnnouncementsScreen, PasswordScreen;
import 'admin_certs.dart';
import 'admin_content.dart';
import 'admin_programs.dart';
import 'admin_website.dart';
import 'admin_placement.dart';
import 'admin_reports.dart';
import 'admin_settings.dart';
import 'admin_staff.dart';
import 'admin_students.dart';
import 'mark_attendance.dart';

/// Wraps a tab-style screen (which has no app bar of its own) in a normal page.
class ToolPage extends StatelessWidget {
  const ToolPage(this.title, this.child, {super.key});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title)), body: child);
}

class StaffMore extends StatelessWidget {
  const StaffMore({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final unread = st.col('messages').where((m) => m['read'] != true).length;
    return Body(children: [
      FCard(
        pad: 14,
        child: Row(children: [
          CircleAvatar(radius: 24, backgroundColor: C.ink, child: Text(s(st.me?['name']).isEmpty ? '?' : s(st.me!['name'])[0].toUpperCase(), style: const TextStyle(color: C.goldBright, fontWeight: FontWeight.w800, fontSize: 20))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s(st.me?['name']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text(s(st.me?['email']), style: const TextStyle(color: C.muted, fontSize: 12.5)),
          ])),
        ]),
      ),
      const Gap(14),
      FCard(
        pad: 8,
        child: Column(children: [
          if (st.can('inbox')) ...[NavRow(Icons.mail_outline, 'Messages', sub: '$unread unread', onTap: () => pushPage(context, const MessagesScreen())), const Divider()],
          if (st.can('attendance')) ...[NavRow(Icons.place_outlined, 'Attendance check-ins', sub: 'Who checked in at the centre', onTap: () => pushPage(context, const AttendanceScreen())), const Divider()],
          if (st.isTeacher ? st.can('attendance') : st.can('students')) ...[NavRow(Icons.fact_check_outlined, 'Mark class attendance', sub: 'Present / absent for a session', onTap: () => pushPage(context, const MarkAttendanceScreen())), const Divider()],
          if (!st.isTeacher && st.can('students')) ...[NavRow(Icons.person_add_alt_1_outlined, 'Add a student', onTap: () => pushPage(context, const AddStudentScreen())), const Divider()],
          if (!st.isTeacher && st.can('programs')) ...[NavRow(Icons.school_outlined, 'Programs', sub: 'Publish, edit details, add tracks', onTap: () => pushPage(context, const AdminProgramsScreen())), const Divider()],
          if (st.can('programs') || st.can('content')) ...[NavRow(Icons.video_library_outlined, 'Learning content', sub: 'Modules, lessons, materials, assignments, quizzes', onTap: () => pushPage(context, const AdminContentScreen())), const Divider()],
          if (!st.isTeacher && st.can('website')) ...[NavRow(Icons.public_rounded, 'Website content', sub: 'Offer bar, partners, stories, FAQs, contact', onTap: () => pushPage(context, const AdminWebsiteScreen())), const Divider()],
          if (!st.isTeacher && st.can('certificates')) ...[NavRow(Icons.workspace_premium_outlined, 'Certificates', sub: 'Eligible, requests and issued', onTap: () => pushPage(context, const ToolPage('Certificates', AdminCertificatesScreen()))), const Divider()],
          if (!st.isTeacher && st.can('placement')) ...[NavRow(Icons.work_outline, 'Placement', sub: 'Jobs, applicants, interviews, employers', onTap: () => pushPage(context, const ToolPage('Placement', AdminPlacementScreen()))), const Divider()],
          if (!st.isTeacher && st.can('reports')) ...[NavRow(Icons.insights_outlined, 'Reports & analytics', onTap: () => pushPage(context, const ReportsScreen())), const Divider()],
          if (!st.isTeacher && st.can('settings')) ...[NavRow(Icons.settings_outlined, 'Settings', sub: 'Admissions, pricing, criteria, attendance, emails', onTap: () => pushPage(context, const AdminSettingsScreen())), const Divider()],
          if (st.role == 'admin') ...[NavRow(Icons.admin_panel_settings_outlined, 'Staff, roles & access', onTap: () => pushPage(context, const AdminStaffScreen())), const Divider()],
          NavRow(Icons.campaign_outlined, 'Announcements', onTap: () => pushPage(context, const StaffAnnouncements())),
          const Divider(),
          NavRow(Icons.lock_outline, 'Change password', onTap: () => pushPage(context, const PasswordScreen())),
        ]),
      ),
      const Gap(14),
      OutlinedButton.icon(onPressed: () => st.logout(), icon: const Icon(Icons.logout), label: const Text('LOG OUT')),
      const Gap(10),
      const Text('For everything else (programs, website content, certificates, placement, settings and staff roles), use the website admin console.', style: TextStyle(color: C.muted, fontSize: 12.5, height: 1.45), textAlign: TextAlign.center),
    ]);
  }
}

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final list = st.col('messages').reversed.toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: Body(onRefresh: st.bootstrap, children: [
        if (list.isEmpty) const Empty('No messages yet.', icon: Icons.mail_outline),
        for (final m in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FCard(
              accent: m['read'] != true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(s(m['name']), style: const TextStyle(fontWeight: FontWeight.w800))),
                  if (m['read'] != true) const TagChip('NEW', kind: 'a'),
                ]),
                Text('${s(m['email'])} · ${fmtDate(s(m['date']))}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                const Gap(8),
                Text(s(m['message']), style: const TextStyle(height: 1.5)),
                const Gap(8),
                Row(children: [
                  TextButton.icon(onPressed: () => launchUrl(Uri.parse('mailto:${m['email']}?subject=${Uri.encodeComponent('Re: your message to Finsang')}')), icon: const Icon(Icons.reply, size: 18), label: const Text('Reply')),
                  TextButton(
                    onPressed: () async {
                      try {
                        await st.toggleMessage(m);
                      } on ApiException catch (e) {
                        if (context.mounted) toast(context, e.message, error: true);
                      }
                    },
                    child: Text(m['read'] == true ? 'Mark unread' : 'Mark read'),
                  ),
                ]),
              ]),
            ),
          ),
      ]),
    );
  }
}

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  String? day;
  String role = '';

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final d = day ?? st.istDay();
    final list = st.col('checkins').where((r) => r['date'] == d && (role.isEmpty || r['role'] == role)).toList()..sort((a, b) => s(a['inAt']).compareTo(s(b['inAt'])));
    final still = list.where((r) => s(r['outAt']).isEmpty).length;
    const labels = {'admin': 'Admin', 'hr': 'HR', 'trainer': 'Teacher', 'student': 'Student'};
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance')),
      body: Body(onRefresh: st.bootstrap, children: [
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text(fmtDate(d)),
              onPressed: () async {
                final p = await showDatePicker(context: context, initialDate: DateTime.parse(d), firstDate: DateTime(2024), lastDate: DateTime.now().add(const Duration(days: 1)));
                if (p != null) setState(() => day = '${p.year}-${p.month.toString().padLeft(2, '0')}-${p.day.toString().padLeft(2, '0')}');
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<String>(isExpanded: true, 
              initialValue: role,
              decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 11)),
              items: [const DropdownMenuItem(value: '', child: Text('Everyone')), for (final e in labels.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
              onChanged: (v) => setState(() => role = v ?? ''),
            ),
          ),
        ]),
        const Gap(12),
        Row(children: [TagChip('${list.length} checked in', kind: 'g'), const SizedBox(width: 8), TagChip('$still still in', kind: 'a')]),
        const Gap(10),
        if (list.isEmpty) const Empty('No check-ins for this day.', icon: Icons.place_outlined),
        for (final r in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FCard(
              pad: 14,
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s(r['name']), style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${labels[r['role']] ?? s(r['role'])}${s(r['pid']).isNotEmpty ? ' · ${st.pname(s(r['pid']))}' : ''}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('In ${istTime(s(r['inAt']))}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  s(r['outAt']).isEmpty ? const TagChip('Still in', kind: 'a') : Text('Out ${istTime(s(r['outAt']))} · ${hoursText(s(r['inAt']), s(r['outAt']))}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                ]),
              ]),
            ),
          ),
      ]),
    );
  }
}

class StaffAnnouncements extends StatefulWidget {
  const StaffAnnouncements({super.key});
  @override
  State<StaffAnnouncements> createState() => _StaffAnnouncementsState();
}

class _StaffAnnouncementsState extends State<StaffAnnouncements> {
  Future<void> _post(AppStore st) async {
    final title = TextEditingController(), body = TextEditingController();
    String type = 'General', prog = 'all';
    final progs = st.isTeacher ? st.programs.where((p) => (st.me?['programs'] as List? ?? const []).contains(p['id'])).toList() : st.programs;
    if (st.isTeacher && progs.isNotEmpty) prog = s(progs.first['id']);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('New announcement'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(isExpanded: true, initialValue: type, decoration: const InputDecoration(labelText: 'Type'), items: [for (final t in ['General', 'Program Update', 'Examination', 'Placement', 'Deadline']) DropdownMenuItem(value: t, child: Text(t))], onChanged: (v) => set(() => type = v ?? type)),
              const Gap(10),
              DropdownButtonFormField<String>(isExpanded: true, 
                initialValue: prog,
                
                decoration: const InputDecoration(labelText: 'Audience'),
                items: [if (!st.isTeacher) const DropdownMenuItem(value: 'all', child: Text('Everyone')), for (final p in progs) DropdownMenuItem(value: s(p['id']), child: Text(s(p['name']), overflow: TextOverflow.ellipsis))],
                onChanged: (v) => set(() => prog = v ?? prog),
              ),
              const Gap(10),
              TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
              const Gap(10),
              TextField(controller: body, maxLines: 4, decoration: const InputDecoration(labelText: 'Message')),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Post'))],
        ),
      ),
    );
    if (ok != true || title.text.trim().isEmpty) return;
    try {
      await st.postAnnouncement(type, title.text.trim(), body.text.trim(), prog);
      if (mounted) toast(context, 'Announcement posted ✓');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final canPost = st.role == 'admin' || st.can('announcements') || st.isTeacher;
    return AnnouncementsScreen(fab: canPost ? FloatingActionButton.extended(onPressed: () => _post(st), backgroundColor: C.gold, foregroundColor: C.ink, icon: const Icon(Icons.add), label: const Text('POST')) : null);
  }
}
