import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/cert_pdf.dart';
import '../../core/files.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/partner.dart';
import '../public/info_screens.dart';
import '../public/more_screen.dart' show ChatScreen, showCallback;
import '../public/partners_screen.dart';

class StudentMore extends StatelessWidget {
  const StudentMore({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final profile = st.profileInfo();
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
          NavRow(Icons.person_outline, 'My profile & documents', sub: profile.complete ? 'Profile complete' : 'Profile ${profile.percent}% complete', onTap: () => pushPage(context, const ProfileScreen())),
          const Divider(),
          NavRow(Icons.campaign_outlined, 'Announcements', onTap: () => pushPage(context, const AnnouncementsScreen())),
          const Divider(),
          NavRow(Icons.workspace_premium_outlined, 'Certificate', onTap: () => pushPage(context, const CertificateScreen())),
          const Divider(),
          NavRow(Icons.work_outline, 'Placement & jobs', onTap: () => pushPage(context, const PlacementScreen())),
          const Divider(),
          NavRow(Icons.handshake_outlined, 'Our partners', sub: '${st.partners.length} organizations behind your program', onTap: () => pushPage(context, const PartnersScreen())),
          const Divider(),
          NavRow(Icons.help_outline_rounded, 'FAQs', onTap: () => pushPage(context, const FaqScreen())),
          const Divider(),
          NavRow(Icons.info_outline_rounded, 'About Finsang', onTap: () => pushPage(context, const AboutScreen())),
          const Divider(),
          NavRow(Icons.support_agent_rounded, 'Contact the team', onTap: () => showCallback(context)),
          if (st.chatOn) ...[const Divider(), NavRow(Icons.smart_toy_outlined, 'Ask the assistant', onTap: () => pushPage(context, const ChatScreen()))],
          const Divider(),
          NavRow(Icons.lock_outline, 'Change password', onTap: () => pushPage(context, const PasswordScreen())),
        ]),
      ),
      const Gap(14),
      OutlinedButton.icon(onPressed: () => st.logout(), icon: const Icon(Icons.logout), label: const Text('LOG OUT')),
    ]);
  }
}

class AnnouncementsScreen extends StatelessWidget {
  const AnnouncementsScreen({super.key, this.fab});
  final Widget? fab;
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final pid = s(st.studentRec()?['program']);
    final list = st.col('announcements').where((a) => st.isStaff || a['prog'] == 'all' || a['prog'] == pid).toList().reversed.toList();
    return Scaffold(
      floatingActionButton: fab,
      appBar: AppBar(title: const Text('Announcements')),
      body: Body(onRefresh: st.bootstrap, children: [
        if (list.isEmpty) const Empty('No announcements yet.', icon: Icons.campaign_outlined),
        for (final a in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FCard(
              accent: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [TagChip(s(a['type']), kind: 'a'), const SizedBox(width: 8), Text(fmtDate(s(a['date'])), style: const TextStyle(color: C.muted, fontSize: 12))]),
                const Gap(8),
                Text(s(a['title']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                const Gap(4),
                Text(s(a['body']), style: const TextStyle(color: Color(0xFF2A2924), height: 1.5)),
              ]),
            ),
          ),
      ]),
    );
  }
}

class CertificateScreen extends StatelessWidget {
  const CertificateScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final me = st.studentRec();
    final cert = st.certOf();
    return Scaffold(
      appBar: AppBar(title: const Text('Certificate')),
      body: Body(onRefresh: st.bootstrap, children: [
        if (cert != null) ...[
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: Colors.white, border: Border.all(color: C.gold, width: 3), boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 20, offset: Offset(0, 8))]),
            child: Column(children: [
              const Logo(size: 54),
              const Gap(10),
              Text('CERTIFICATE OF COMPLETION', style: TextStyle(color: C.goldDark, fontWeight: FontWeight.w800, letterSpacing: 2, fontSize: 12)),
              const Gap(14),
              const Text('This is to certify that', style: TextStyle(color: C.muted)),
              Text(s(cert['name']), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
              const Gap(8),
              Text('has successfully completed the Finsang 360° Career Program', textAlign: TextAlign.center, style: const TextStyle(height: 1.4)),
              Text(st.pname(s(cert['pid'])), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const Gap(14),
              Text('Issued ${fmtDate(s(cert['date']))} · Score ${cert['score']}%', style: const TextStyle(color: C.muted)),
              const Gap(4),
              Text('ID ${s(cert['id'])}', style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
            ]),
          ),
          const Gap(14),
          GoldButton(text: 'DOWNLOAD / SHARE PDF', icon: Icons.picture_as_pdf_rounded, onTap: () async {
            try {
              await shareCertificatePdf(cert, st.pname(s(cert['pid'])));
            } catch (_) {
              if (context.mounted) toast(context, 'Could not create the PDF on this device.', error: true);
            }
          }),
          const Gap(10),
          OutlinedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: s(cert['id'])));
              toast(context, 'Certificate ID copied. Anyone can verify it in the app under More → Verify a certificate.');
            },
            icon: const Icon(Icons.copy),
            label: const Text('COPY CERTIFICATE ID'),
          ),
        ] else if (me != null) ...[
          () {
            final el = st.eligibility(me);
            return FCard(
              accent: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Eligibility for the ${st.pname(s(me['program']))} certificate', style: Theme.of(context).textTheme.titleLarge),
                const Gap(12),
                _Row('Program completion', el.progress, n(st.criteria['progress'], 80), el.progressOk),
                _Row('Assessment score', el.score, n(st.criteria['score'], 60), el.scoreOk),
                const Gap(8),
                if (el.ok)
                  st.certRequested
                      ? const TagChip('Request sent to the admin', kind: 'g')
                      : FilledButton(
                          onPressed: () async {
                            try {
                              await st.requestCertificate();
                              if (context.mounted) toast(context, 'Certificate request sent to the admin');
                            } on ApiException catch (e) {
                              if (context.mounted) toast(context, e.message, error: true);
                            }
                          },
                          child: const Text('REQUEST CERTIFICATE'))
                else
                  const Text('Complete the remaining criteria to become eligible.', style: TextStyle(color: C.muted)),
              ]),
            );
          }(),
        ],
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, this.need, this.ok);
  final String label;
  final int value, need;
  final bool ok;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label, style: const TextStyle(fontWeight: FontWeight.w600)), Text('$value% / $need% ${ok ? '✓' : ''}', style: TextStyle(color: ok ? C.green : C.muted, fontWeight: FontWeight.w700))]),
          const Gap(6),
          ProgressBar((need == 0 ? 1 : value / need).toDouble(), height: 6),
        ]),
      );
}

class PlacementScreen extends StatelessWidget {
  const PlacementScreen({super.key, this.embedded = false});
  final bool embedded;
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final me = st.studentRec();
    final pid = s(me?['program']);
    final readiness = me == null ? 0 : ((st.progressOf(me) * .5) + (st.scoreOf(me) * .5)).round();
    final jobs = st.col('jobs');
    final body = Body(onRefresh: st.bootstrap, children: [
        FCard(
          dark: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Placement readiness', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white)),
            const Gap(8),
            ProgressBar(readiness / 100, onDark: true),
            const Gap(6),
            Text('$readiness% · based on your progress and scores', style: const TextStyle(color: Color(0xFFA9A79D), fontSize: 12.5)),
          ]),
        ),
        const Heading('Openings from our partners'),
        if (jobs.isEmpty) const Empty('No openings right now.', icon: Icons.work_outline),
        for (final j in jobs)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FCard(
              accent: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (st.partnerById(s(j['org'])) != null) ...[PartnerLogo(st.partnerById(s(j['org']))!, size: 38), const SizedBox(width: 10)],
                  Expanded(child: Text(s(j['title']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5))),
                  TagChip(s(j['type']), kind: j['type'] == 'Internship' ? 't' : 'g'),
                ]),
                Text('${s(j['company'])} · ${s(j['loc'])}', style: const TextStyle(color: C.muted)),
                const Gap(6),
                Text(s(j['desc']), style: const TextStyle(height: 1.45, fontSize: 13.5)),
                const Gap(8),
                Builder(builder: (c) {
                  final applied = st.appliedTo(s(j['id']));
                  final minOk = me != null && readiness >= n(j['min'], 0);
                  final fits = s(j['prog']) == 'any' || s(j['prog']) == pid || s(j['prog']).isEmpty;
                  return Row(children: [
                    TagChip('Min readiness ${j['min']}%'),
                    const Spacer(),
                    applied
                        ? const TagChip('Applied ✓', kind: 'g')
                        : FilledButton(
                            onPressed: (!minOk || !fits)
                                ? null
                                : () async {
                                    try {
                                      await st.applyJob(j);
                                      if (c.mounted) toast(c, 'Application submitted ✓');
                                    } on ApiException catch (e) {
                                      if (c.mounted) toast(c, e.message, error: true);
                                    }
                                  },
                            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
                            child: Text(!fits ? 'OTHER TRACK' : !minOk ? 'NOT YET ELIGIBLE' : 'APPLY'),
                          ),
                  ]);
                }),
              ]),
            ),
          ),
      ]);
    return embedded ? body : Scaffold(appBar: AppBar(title: const Text('Placement & jobs')), body: body);
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool busy = false;

  Future<void> _upload(AppStore st, String type) async {
    final r = await FilePicker.platform.pickFiles(withData: true, type: FileType.custom, allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx']);
    if (r == null || r.files.isEmpty || r.files.first.bytes == null) return;
    setState(() => busy = true);
    try {
      await st.uploadDocument(type, '', r.files.first.bytes!, r.files.first.name);
      if (mounted) toast(context, 'Document uploaded. It will be reviewed by the team.');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final me = st.studentRec();
    final info = st.profileInfo();
    final docs = st.col('documents').where((d) => d['email'] == st.me?['email']).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('My profile')),
      body: Body(onRefresh: st.bootstrap, children: [
        FCard(
          accent: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s(st.me?['name']), style: Theme.of(context).textTheme.headlineSmall),
            Text(s(st.me?['email']), style: const TextStyle(color: C.muted)),
            if (me != null) ...[
              const Gap(10),
              Wrap(spacing: 8, runSpacing: 6, children: [
                TagChip(st.pname(s(me['program'])), kind: 'a'),
                if (s(me['city']).isNotEmpty) TagChip(s(me['city'])),
                if (s(me['college']).isNotEmpty) TagChip(s(me['college'])),
                TagChip('Fee: ${s(me['feeStatus'])}', kind: me['feeStatus'] == 'Paid' ? 'g' : 'a'),
              ]),
            ],
            const Gap(14),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Profile completeness', style: TextStyle(fontWeight: FontWeight.w700)), Text('${info.percent}%', style: const TextStyle(fontWeight: FontWeight.w800))]),
            const Gap(6),
            ProgressBar(info.percent / 100),
            if (!info.complete) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Still needed: ${info.missing.join(', ')}', style: const TextStyle(color: C.muted, fontSize: 12.5))),
          ]),
        ),
        const Heading('Documents', sub: 'PDF, JPG, PNG or Word · up to 10 MB'),
        for (final t in docTypes)
          Builder(builder: (c) {
            final mine = docs.where((d) => d['type'] == t[0]).toList();
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FCard(
                pad: 14,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t[0], style: const TextStyle(fontWeight: FontWeight.w800)), Text(t[1], style: const TextStyle(color: C.muted, fontSize: 12.5))])),
                    OutlinedButton(onPressed: busy ? null : () => _upload(st, t[0]), style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)), child: Text(mine.isEmpty ? 'UPLOAD' : 'ADD')),
                  ]),
                  for (final d in mine)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(children: [
                        const Icon(Icons.insert_drive_file_outlined, size: 18, color: C.goldDark),
                        const SizedBox(width: 8),
                        Expanded(child: InkWell(onTap: () => openPortalFile(context, st, s(d['fileId']), s(d['fileName'])), child: Text(s(d['title']), overflow: TextOverflow.ellipsis, style: const TextStyle(decoration: TextDecoration.underline)))),
                        TagChip(s(d['status']), kind: d['status'] == 'Verified' ? 'g' : d['status'] == 'Rejected' ? 'r' : 'a'),
                        if (d['status'] != 'Verified')
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: () async {
                              try {
                                await st.deleteDocument(s(d['id']));
                              } on ApiException catch (e) {
                                if (c.mounted) toast(c, e.message, error: true);
                              }
                            },
                          ),
                      ]),
                    ),
                  for (final d in mine.where((d) => d['status'] == 'Rejected' && s(d['note']).isNotEmpty))
                    Padding(padding: const EdgeInsets.only(top: 4), child: Text('Reviewer note: ${s(d['note'])}', style: const TextStyle(color: C.red, fontSize: 12.5))),
                ]),
              ),
            );
          }),
      ]),
    );
  }
}

class PasswordScreen extends StatefulWidget {
  const PasswordScreen({super.key});
  @override
  State<PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends State<PasswordScreen> {
  final cur = TextEditingController(), nw = TextEditingController();
  bool busy = false;

  Future<void> _go() async {
    if (nw.text.length < 8) {
      toast(context, 'New password must be at least 8 characters.', error: true);
      return;
    }
    setState(() => busy = true);
    try {
      await context.read<AppStore>().changePassword(cur.text, nw.text);
      if (mounted) {
        toast(context, 'Password changed ✓');
        Navigator.pop(context);
      }
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Change password')),
        body: Body(children: [
          TextField(controller: cur, obscureText: true, decoration: const InputDecoration(labelText: 'Current password')),
          const Gap(12),
          TextField(controller: nw, obscureText: true, decoration: const InputDecoration(labelText: 'New password (min 8)')),
          const Gap(16),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : _go, child: Text(busy ? 'SAVING…' : 'CHANGE PASSWORD'))),
        ]),
      );
}
