import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

extension SettingsApi on AppStore {
  /// Always sends the full site object because the server rebuilds it.
  Future<void> saveSiteFields(Map<String, dynamic> patch) => saveSettings(site: {...site, ...patch});

  Future<void> saveCriteria(int progress, int score, int attendance) =>
      saveSettings(criteria: {...criteria, 'progress': progress.clamp(0, 100), 'score': score.clamp(0, 100), 'attendance': attendance.clamp(0, 100)});

  Future<void> saveAttendanceLocation({required String name, required double lat, required double lng, required int radius}) async {
    if (!(lat.abs() <= 90 && lng.abs() <= 180)) throw ApiException('Enter a valid latitude and longitude.');
    await saveSiteFields({'attName': name.trim(), 'attLat': lat, 'attLng': lng, 'attRadius': radius.clamp(20, 1000)});
  }

  Future<J> loadMail() => api.get('/api/admin/mail');
  Future<J> setMailEnabled(J mail, bool enabled) {
    final steps = asList(asMap(mail['settings'])['steps']);
    return api.put('/api/admin/mail', {'enabled': enabled, 'steps': steps});
  }

  Future<void> sendMailTest(String to) async {
    await api.post('/api/admin/mail/test', {'to': to.trim()});
  }

  Future<J> runMailNow() => api.post('/api/admin/mail/run', {});
}

J asMap(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});
  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  final fee = TextEditingController(), mrp = TextEditingController();
  final cProg = TextEditingController(), cScore = TextEditingController(), cAtt = TextEditingController();
  final aName = TextEditingController(), aLat = TextEditingController(), aLng = TextEditingController(), aRad = TextEditingController();
  final testTo = TextEditingController();
  bool loaded = false;
  String busy = '';
  String locMsg = '';
  J? mail;
  String mailErr = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() {
    for (final c in [fee, mrp, cProg, cScore, cAtt, aName, aLat, aLng, aRad, testTo]) {
      c.dispose();
    }
    super.dispose();
  }

  void _init() {
    final st = context.read<AppStore>();
    final site = st.site, cr = st.criteria;
    fee.text = '${st.fee}';
    mrp.text = '${st.mrp}';
    cProg.text = '${n(cr['progress'], 80)}';
    cScore.text = '${n(cr['score'], 60)}';
    cAtt.text = '${n(cr['attendance'], 75)}';
    aName.text = s(site['attName']);
    aLat.text = site['attLat'] is num ? '${site['attLat']}' : '';
    aLng.text = site['attLng'] is num ? '${site['attLng']}' : '';
    aRad.text = '${n(site['attRadius'], 100)}';
    setState(() => loaded = true);
    if (st.can('settings')) _loadMail(st);
  }

  Future<void> _loadMail(AppStore st) async {
    try {
      final m = await st.loadMail();
      if (mounted) setState(() => mail = m);
    } on ApiException catch (e) {
      if (mounted) setState(() => mailErr = e.message);
    }
  }

  Future<void> _run(String key, Future<void> Function() fn, String ok) async {
    setState(() => busy = key);
    try {
      await fn();
      if (mounted) toast(context, ok);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = '');
    }
  }

  Future<void> _here() async {
    setState(() => locMsg = 'Finding your location…');
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw ApiException('Location is switched off. Turn on GPS and try again.');
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) throw ApiException('Location permission is blocked. Allow it in your phone settings or type the coordinates.');
      final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.best, timeLimit: Duration(seconds: 25)));
      if (!mounted) return;
      setState(() {
        aLat.text = p.latitude.toStringAsFixed(6);
        aLng.text = p.longitude.toStringAsFixed(6);
        locMsg = 'Location found (accuracy about ${p.accuracy.round()} m). Press Save location.';
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => locMsg = e.message);
    } catch (_) {
      if (mounted) setState(() => locMsg = 'Could not get your location. Type the latitude and longitude instead.');
    }
  }

  Widget _num(TextEditingController c, String label, {bool decimal = false}) => TextField(
        controller: c,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal, signed: decimal),
        decoration: InputDecoration(labelText: label),
      );

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    if (!st.can('settings')) {
      return Scaffold(appBar: AppBar(title: const Text('Settings')), body: const Empty('You do not have access to settings.', icon: Icons.lock_outline));
    }
    if (!loaded) return Scaffold(appBar: AppBar(title: const Text('Settings')), body: const Center(child: CircularProgressIndicator()));
    final open = st.site['applicationsOpen'] == true;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Body(onRefresh: () async {
        await st.bootstrap();
        await _loadMail(st);
      }, children: [
        FCard(
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: C.goldDark,
            title: const Text('Admissions open', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(open ? 'The public site is accepting applications.' : 'New applications are closed.'),
            value: open,
            onChanged: busy == 'open' ? null : (v) => _run('open', () => st.saveSiteFields({'applicationsOpen': v}), v ? 'Admissions opened' : 'Admissions closed'),
          ),
        ),
        const Gap(14),
        FCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Pricing', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const Gap(10),
            Row(children: [Expanded(child: _num(fee, 'Sale price (₹)')), const SizedBox(width: 10), Expanded(child: _num(mrp, 'Original price (₹)'))]),
            const Gap(12),
            GoldButton(text: 'SAVE PRICING', busy: busy == 'price', onTap: () => _run('price', () => st.saveSiteFields({'fee': n(fee.text), 'mrp': n(mrp.text)}), 'Pricing saved ✓')),
          ]),
        ),
        const Gap(14),
        FCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Certificate criteria', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const Text('Minimum percentages (0-100) a student needs to qualify.', style: TextStyle(color: C.muted, fontSize: 12.5)),
            const Gap(10),
            Row(children: [Expanded(child: _num(cProg, 'Progress %')), const SizedBox(width: 10), Expanded(child: _num(cScore, 'Score %')), const SizedBox(width: 10), Expanded(child: _num(cAtt, 'Attendance %'))]),
            const Gap(12),
            GoldButton(text: 'SAVE CRITERIA', busy: busy == 'crit', onTap: () => _run('crit', () => st.saveCriteria(n(cProg.text), n(cScore.text), n(cAtt.text)), 'Criteria saved ✓')),
          ]),
        ),
        const Gap(14),
        FCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Attendance location', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const Text('Check-ins are accepted only within this radius of the centre.', style: TextStyle(color: C.muted, fontSize: 12.5)),
            const Gap(10),
            TextField(controller: aName, decoration: const InputDecoration(labelText: 'Centre name')),
            const Gap(10),
            Row(children: [Expanded(child: _num(aLat, 'Latitude', decimal: true)), const SizedBox(width: 10), Expanded(child: _num(aLng, 'Longitude', decimal: true))]),
            const Gap(10),
            _num(aRad, 'Allowed radius (20-1000 m)'),
            const Gap(10),
            OutlinedButton.icon(onPressed: _here, icon: const Icon(Icons.my_location), label: const Text('USE MY CURRENT LOCATION')),
            if (locMsg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(locMsg, style: const TextStyle(color: C.muted, fontSize: 12.5))),
            const Gap(12),
            GoldButton(
              text: 'SAVE LOCATION',
              busy: busy == 'loc',
              onTap: () {
                final la = double.tryParse(aLat.text.trim()), ln = double.tryParse(aLng.text.trim());
                if (la == null || ln == null) return toast(context, 'Enter a valid latitude and longitude.', error: true);
                _run('loc', () => st.saveAttendanceLocation(name: aName.text, lat: la, lng: ln, radius: n(aRad.text, 100)), 'Attendance location saved ✓');
              },
            ),
          ]),
        ),
        const Gap(14),
        _mailCard(st),
      ]),
    );
  }

  Widget _mailCard(AppStore st) {
    final m = mail;
    String when(dynamic t) {
      final x = s(t);
      return x.isEmpty ? '' : '${fmtDate(x)} ${istTime(x)}';
    }

    return FCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Student emails', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const Gap(8),
        if (m == null)
          Text(mailErr.isEmpty ? 'Loading…' : mailErr, style: TextStyle(color: mailErr.isEmpty ? C.muted : C.red))
        else ...[
          Builder(builder: (_) {
            final configured = m['configured'] == true;
            final pending = n(m['pending']);
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(configured ? Icons.check_circle : Icons.warning_amber_rounded, color: configured ? C.green : C.goldDark, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  configured
                      ? 'Sent through ${s(m['via'])} from ${s(m['from'])}.${pending > 0 ? ' $pending waiting to be sent.' : ''}'
                      : 'Email is not set up on the server yet. Emails wait in the queue${pending > 0 ? ' ($pending waiting)' : ''} until SMTP is added.',
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ),
            ]);
          }),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: C.goldDark,
            title: const Text('Onboarding emails'),
            subtitle: const Text('Send the sequence to new students'),
            value: asMap(m['settings'])['enabled'] != false,
            onChanged: busy == 'mailon' ? null : (v) => _run('mailon', () async {
                  final r = await st.setMailEnabled(m, v);
                  if (mounted) setState(() => mail = {...m, ...r});
                }, v ? 'Onboarding emails on' : 'Onboarding emails off'),
          ),
          const Text('Sequence', style: TextStyle(fontWeight: FontWeight.w700)),
          const Text('Edit the wording on the website.', style: TextStyle(color: C.muted, fontSize: 12)),
          const Gap(6),
          for (final step in asList(asMap(m['settings'])['steps']))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                TagChip(n(step['day']) == 0 ? 'Day 0' : 'Day ${n(step['day'])}', kind: step['on'] == false ? 'm' : 'a'),
                const SizedBox(width: 8),
                Expanded(child: Text(s(step['subject']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
              ]),
            ),
          const Divider(height: 26),
          Row(children: [
            Expanded(child: TextField(controller: testTo, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Send a test email to…'))),
            const SizedBox(width: 10),
            OutlinedButton(
              onPressed: m['configured'] == true && busy != 'test' ? () => _run('test', () => st.sendMailTest(testTo.text), 'Test email sent to ${testTo.text.trim()}') : null,
              child: const Text('SEND TEST'),
            ),
          ]),
          const Gap(14),
          Row(children: [
            const Expanded(child: Text('Recent emails', style: TextStyle(fontWeight: FontWeight.w800))),
            TextButton.icon(
              onPressed: m['configured'] == true && busy != 'run'
                  ? () => _run('run', () async {
                        final r = await st.runMailNow();
                        if (mounted) setState(() => mail = {...m, ...r});
                      }, 'Done. Check the status of each email below.')
                  : null,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(busy == 'run' ? 'Sending…' : 'Send / retry now'),
            ),
          ]),
          if (asList(m['rows']).isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('No emails yet.', style: TextStyle(color: C.muted))),
          for (final r in asList(m['rows']))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s(r['to_email']), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    Text(s(r['subject']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                    if (s(r['error']).isNotEmpty && r['status'] != 'skipped') Text(s(r['error']), style: const TextStyle(color: C.red, fontSize: 11.5)),
                    Text(when(r['sent_at'] ?? r['send_at']), style: const TextStyle(color: C.muted, fontSize: 11.5)),
                  ]),
                ),
                const SizedBox(width: 8),
                TagChip(s(r['status']), kind: r['status'] == 'sent' ? 'g' : r['status'] == 'failed' ? 'r' : 'm'),
              ]),
            ),
        ],
      ]),
    );
  }
}
