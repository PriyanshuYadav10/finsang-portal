import 'dart:math';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

List<J> asList(dynamic v) => v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : <J>[];
String s(dynamic v) => v == null ? '' : v.toString();
int n(dynamic v, [int d = 0]) => v is num ? v.round() : (int.tryParse(s(v)) ?? d);

String todayIso() {
  final d = DateTime.now();
  return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

final _rnd = Random();
String uid(String prefix) => '$prefix${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}${_rnd.nextInt(1 << 20).toRadixString(36).toUpperCase()}';

/// Modules open one after another: a module unlocks when every lesson of the earlier ones is done.
class ModuleState {
  ModuleState(this.total, this.done, this.locked);
  final int total, done;
  final bool locked;
  bool get complete => total > 0 && done == total;
}

class Eligibility {
  Eligibility(this.progress, this.score, this.progressOk, this.scoreOk);
  final int progress, score;
  final bool progressOk, scoreOk;
  bool get ok => progressOk && scoreOk;
}

class ProfileInfo {
  ProfileInfo(this.percent, this.missing, this.rejected);
  final int percent, rejected;
  final List<String> missing;
  bool get complete => missing.isEmpty;
}

/// A friendly level label from overall progress.
String levelOf(int progress) => progress >= 75 ? 'Pro' : progress >= 50 ? 'Achiever' : progress >= 25 ? 'Explorer' : 'Starter';

const docTypes = [
  ['ID proof', 'Aadhaar, PAN, passport or driving licence'],
  ['Photograph', 'A recent passport-size photo'],
  ['10th marksheet', 'Class 10 marksheet or certificate'],
  ['12th marksheet', 'Class 12 marksheet or certificate'],
  ['Graduation / diploma marksheet', 'Latest semester or final marksheet'],
  ['Resume / CV', 'PDF or Word'],
  ['Other document', 'Certificates, letters or anything else'],
];

/// All app data and actions. The server stays the source of truth: every change is sent to /api/sync,
/// where it is checked again against the user's role.
class AppStore extends ChangeNotifier {
  AppStore(this.api);

  final Api api;
  J? me;
  J state = {};
  bool ready = false;
  bool busy = false;
  bool introSeen = true;
  J defaults = {};

  Future<void> finishIntro() async {
    introSeen = true;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool('introSeen', true);
  }

  // ---------- session ----------
  String get role => s(me?['role']);
  bool get loggedIn => me != null;
  bool get isStudent => role == 'student';
  bool get isTeacher => role == 'trainer';
  bool get isStaff => role == 'admin' || role == 'hr' || role == 'trainer';
  List<String> get perms => (me?['perms'] as List? ?? const []).map((e) => s(e)).toList();
  bool can(String k) => role == 'admin' || perms.contains('*') || perms.contains(k);

  /// "Remember me": when it was switched off at the last login, the session is not kept after the app is closed.
  Future<void> init() async {
    await api.load();
    try {
      final p = await SharedPreferences.getInstance();
      if (!(p.getBool('remember') ?? true) && api.hasSession) await api.clearSession();
    } catch (_) {}
    try {
      defaults = Map<String, dynamic>.from(jsonDecode(await rootBundle.loadString('assets/defaults.json')) as Map);
    } catch (_) {}
    try {
      introSeen = (await SharedPreferences.getInstance()).getBool('introSeen') ?? false;
    } catch (_) {
      introSeen = true;
    }
    try {
      await bootstrap();
    } catch (_) {
      // offline at start: the public screens still open
    }
    ready = true;
    notifyListeners();
  }

  Future<void> bootstrap() async {
    final r = await api.get('/api/bootstrap');
    me = r['me'] is Map ? Map<String, dynamic>.from(r['me'] as Map) : null;
    state = r['state'] is Map ? Map<String, dynamic>.from(r['state'] as Map) : {};
    notifyListeners();
  }

  /// The email and choice saved by "Remember me" on the login screen.
  static Future<({String email, bool remember})> rememberedLogin() async {
    try {
      final p = await SharedPreferences.getInstance();
      return (email: p.getString('rememberedEmail') ?? '', remember: p.getBool('remember') ?? true);
    } catch (_) {
      return (email: '', remember: true);
    }
  }

  Future<String?> login(String email, String password, {bool remember = true}) async {
    try {
      await api.post('/api/login', {'email': email.trim(), 'password': password});
      try {
        final p = await SharedPreferences.getInstance();
        await p.setBool('remember', remember);
        if (remember) {
          await p.setString('rememberedEmail', email.trim());
        } else {
          await p.remove('rememberedEmail');
        }
      } catch (_) {}
      await bootstrap();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<void> logout() async {
    try {
      await api.post('/api/logout');
    } catch (_) {}
    await api.clearSession();
    me = null;
    await bootstrap().catchError((_) {});
    notifyListeners();
  }

  // ---------- selectors ----------
  List<J> col(String k) => asList(state[k]);
  List<J> get programs => col('programs');
  J? program(String id) {
    for (final p in programs) {
      if (p['id'] == id) return p;
    }
    return null;
  }

  String pname(String id) => s(program(id)?['name']).isEmpty ? id : s(program(id)!['name']);
  J get site => state['site'] is Map ? Map<String, dynamic>.from(state['site'] as Map) : {};
  /// The website's content: built-in text with whatever the admin edited on top (same rule as the website).
  J get cms => _merge(defaults, content) as J;
  static dynamic _merge(dynamic d, dynamic c) {
    if (d is List) return c is List && c.isNotEmpty ? c : d;
    if (d is Map) {
      final o = <String, dynamic>{};
      for (final k in d.keys) {
        o['$k'] = _merge(d[k], c is Map ? c[k] : null);
      }
      return o;
    }
    if (d is bool) return c is bool ? c : d;
    return c is String && c.isNotEmpty ? c : d;
  }

  /// Text with the website's placeholders filled in.
  String fx(dynamic t) => s(t).replaceAll('{fee}', rupees(fee)).replaceAll('{count}', '5+').replaceAll('{months}', '3').replaceAll('{org}', s(cms['partners'] is List && (cms['partners'] as List).isNotEmpty ? ((cms['partners'] as List).first as Map)['name'] : 'Finsang'));

  /// Partners with the built-in logo and website filled in where the admin left them empty.
  List<J> get partners {
    final defs = asList(defaults['partners']);
    return asList(cms['partners']).map((p) {
      final d = defs.where((x) => x['id'] == p['id']).toList();
      if (d.isNotEmpty && (s(p['logo']).isEmpty || s(p['web']).isEmpty)) {
        return {...p, 'logo': s(p['logo']).isEmpty ? d.first['logo'] : p['logo'], 'wide': p['wide'] == true || d.first['wide'] == true, 'web': s(p['web']).isEmpty ? d.first['web'] : p['web']};
      }
      return p;
    }).toList();
  }

  J? partnerById(String id) {
    for (final p in partners) {
      if (p['id'] == id) return p;
    }
    return null;
  }

  J get content => state['content'] is Map ? Map<String, dynamic>.from(state['content'] as Map) : {};
  J get criteria => state['criteria'] is Map ? Map<String, dynamic>.from(state['criteria'] as Map) : {'progress': 80, 'score': 60};
  bool get chatOn => state['chatOn'] == true;

  int get fee => n(site['fee']);
  int get mrp => site['mrp'] == null ? 35000 : n(site['mrp']);
  String rupees(int v) {
    final t = v.toString();
    if (t.length <= 3) return '₹$t';
    final last = t.substring(t.length - 3);
    var rest = t.substring(0, t.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '₹${parts.join(',')},$last';
  }

  J? studentRec([String? email]) {
    final e = email ?? s(me?['email']);
    for (final x in col('students')) {
      if (x['email'] == e) return x;
    }
    return null;
  }

  List<J> modulesOf(String pid) => asList(program(pid)?['modules']);
  List<J> videosOf(String pid) => [
        for (final m in modulesOf(pid)) ...asList(m['videos']).map((v) => {...v, 'moduleId': m['id'], 'moduleTitle': m['title']})
      ];
  List<J> assignmentsOf(String pid) => asList(program(pid)?['assignments']);
  List<J> questionsOf(String pid) {
    final mods = modulesOf(pid);
    return asList(program(pid)?['quiz']).map((q) {
      final m = mods.firstWhere((x) => x['id'] == q['mid'], orElse: () => mods.isNotEmpty ? mods.first : {'title': 'General'});
      return {...q, 'topic': s(m['title'])};
    }).toList();
  }

  List<J> papersOf(String pid) => asList(program(pid)?['papers']);

  Map<String, dynamic> get watched {
    final w = state['watched'];
    if (w is Map) {
      final mine = w[s(me?['email'])];
      if (mine is Map) return Map<String, dynamic>.from(mine);
    }
    return {};
  }

  bool lessonDone(String id) => watched[id] == true;

  List<J> mySubmissions() => col('submissions').where((x) => x['email'] == me?['email']).toList();
  J? submissionFor(String aid) {
    for (final x in mySubmissions()) {
      if (x['aid'] == aid) return x;
    }
    return null;
  }

  String assignmentStatus(J a) {
    final sub = submissionFor(s(a['id']));
    if (sub != null) return s(sub['status']);
    return s(a['due']).compareTo(todayIso()) < 0 && s(a['due']).isNotEmpty ? 'Overdue' : 'Pending';
  }

  int progressOf(J st) {
    if (st['dyn'] != true) return n(st['progress']);
    final vids = videosOf(s(st['program'])), as = assignmentsOf(s(st['program']));
    final total = vids.length + as.length;
    if (total == 0) return 0;
    final w = state['watched'] is Map && (state['watched'] as Map)[st['email']] is Map ? Map<String, dynamic>.from((state['watched'] as Map)[st['email']] as Map) : {};
    final seen = vids.where((v) => w[v['id']] == true).length;
    final sub = col('submissions').where((x) => x['email'] == st['email'] && x['pid'] == st['program']).length;
    return ((seen + sub) / total * 100).round().clamp(0, 100);
  }

  int scoreOf(J st) {
    if (st['dyn'] != true) return n(st['score']);
    final pcts = <double>[];
    for (final r in col('results').where((r) => r['email'] == st['email'])) {
      final t = n(r['total'], 1);
      pcts.add(n(r['score']) / (t == 0 ? 1 : t) * 100);
    }
    for (final x in col('submissions').where((x) => x['email'] == st['email'] && x['status'] == 'Evaluated')) {
      final a = assignmentsOf(s(x['pid'])).firstWhere((a) => a['id'] == x['aid'], orElse: () => {'marks': 100});
      pcts.add(n(x['marks']) / max(1, n(a['marks'], 100)) * 100);
    }
    if (pcts.isEmpty) return 0;
    return (pcts.reduce((a, b) => a + b) / pcts.length).round();
  }

  Eligibility eligibility(J st) {
    final c = criteria, p = progressOf(st), sc = scoreOf(st);
    return Eligibility(p, sc, p >= n(c['progress'], 80), sc >= n(c['score'], 60));
  }

  List<ModuleState> moduleStates(String pid) {
    var open = true;
    final w = watched;
    return modulesOf(pid).map((m) {
      final vids = asList(m['videos']);
      final done = vids.where((v) => w[v['id']] == true).length;
      final st = ModuleState(vids.length, done, !open);
      if (!(vids.isNotEmpty && done == vids.length)) open = false;
      return st;
    }).toList();
  }

  bool lessonLocked(String pid, String vid) {
    final mods = modulesOf(pid), st = moduleStates(pid);
    for (var i = 0; i < mods.length; i++) {
      if (asList(mods[i]['videos']).any((v) => v['id'] == vid)) return st[i].locked;
    }
    return false;
  }

  J? certOf([String? email]) {
    final e = email ?? s(me?['email']);
    for (final c in col('certs')) {
      if (c['email'] == e) return c;
    }
    return null;
  }

  bool get certRequested => (state['certReq'] as List? ?? const []).contains(me?['email']);

  ProfileInfo profileInfo() {
    final docs = col('documents').where((d) => d['email'] == me?['email']).toList();
    bool has(String t) => docs.any((d) => d['type'] == t);
    final marks = ['10th marksheet', '12th marksheet', 'Graduation / diploma marksheet'].any(has);
    final items = {'ID proof': has('ID proof'), 'Photograph': has('Photograph'), 'A marksheet': marks, 'Resume / CV': has('Resume / CV')};
    final done = items.values.where((v) => v).length;
    return ProfileInfo((done / items.length * 100).round(), items.entries.where((e) => !e.value).map((e) => e.key).toList(),
        docs.where((d) => d['status'] == 'Rejected').length);
  }

  // ---------- writes ----------
  Future<void> _sync(J payload) async {
    try {
      await api.post('/api/sync', payload);
    } on ApiException {
      await bootstrap().catchError((_) {});
      rethrow;
    }
  }

  void _put(String coll, J rec) {
    final list = col(coll);
    final i = list.indexWhere((x) => x['id'] == rec['id']);
    if (i < 0) {
      list.add(rec);
    } else {
      list[i] = rec;
    }
    state[coll] = list;
  }

  /// Changes the student's focus track (the website lets students do this too).
  Future<void> switchProgram(String pid) async {
    final st = studentRec();
    if (st == null) return;
    await saveRecord('students', {...st, 'program': pid});
  }

  /// Short to-do style notifications, like the website's bell.
  List<(String, String, String)> notifications() {
    final out = <(String, String, String)>[];
    if (isStudent) {
      final me = studentRec();
      if (me != null) {
        for (final a in assignmentsOf(s(me['program']))) {
          final stt = assignmentStatus(a);
          if (stt == 'Overdue' || stt == 'Pending') out.add((stt == 'Overdue' ? '⏰' : '📤', s(a['title']), '${stt == 'Overdue' ? 'Overdue · was due' : 'Due'} ${s(a['due'])}'));
        }
        for (final x in mySubmissions().where((x) => x['status'] == 'Evaluated')) {
          out.add(('✅', 'Evaluated: ${s(x['title'])}', 'Scored ${x['marks']}${s(x['feedback']).isNotEmpty ? ' · ${s(x['feedback'])}' : ''}'));
        }
        for (final d in col('documents').where((d) => d['email'] == me['email'] && d['status'] == 'Rejected')) {
          out.add(('⚠️', 'Document rejected: ${s(d['type'])}', s(d['note']).isEmpty ? 'Please upload it again.' : s(d['note'])));
        }
        for (final a in col('announcements').where((a) => a['prog'] == 'all' || a['prog'] == me['program']).toList().reversed.take(4)) {
          out.add(('🔔', s(a['title']), s(a['type'])));
        }
      }
    } else {
      final apps = col('applications').where((a) => ['Pending', 'Under Review'].contains(a['status'])).toList();
      for (final a in apps.take(4)) {
        out.add(('📥', 'New application: ${s(a['name'])}', pname(s(a['program']))));
      }
      final unread = col('messages').where((m) => m['read'] != true).length;
      if (unread > 0) out.add(('✉️', '$unread unread message${unread == 1 ? '' : 's'}', 'Open Messages'));
      final review = col('submissions').where((x) => x['status'] == 'Submitted').length;
      if (review > 0) out.add(('📝', '$review submission${review == 1 ? '' : 's'} to review', 'Open Reviews'));
      for (final x in col('students').where((x) => progressOf(x) < 50).take(3)) {
        out.add(('⚠️', '${s(x['name'])} needs attention', 'Progress ${progressOf(x)}%'));
      }
    }
    return out;
  }

  Future<void> setLesson(String id, bool done) async {
    final w = watched;
    w[id] = done;
    final all = state['watched'] is Map ? Map<String, dynamic>.from(state['watched'] as Map) : <String, dynamic>{};
    all[s(me?['email'])] = w;
    state['watched'] = all;
    notifyListeners();
    await _sync({'watched': w});
  }

  Future<void> saveResult(String title, int score, int total, String mode) async {
    final st = studentRec();
    if (st == null) return;
    final rec = {'id': uid('R'), 'email': me!['email'], 'pid': st['program'], 'title': title, 'score': score, 'total': total, 'date': todayIso(), 'mode': mode};
    _put('results', rec);
    notifyListeners();
    await _sync({'changes': {'results': {'upsert': [rec], 'del': []}}});
  }

  Future<void> submitAssignment(J a, {String link = '', String note = '', Uint8List? bytes, String? fileName}) async {
    final st = studentRec();
    if (st == null) throw ApiException('No enrollment found for this account.');
    if (link.trim().isEmpty && bytes == null) throw ApiException('Add a link or choose a file.');
    J? up;
    if (bytes != null) {
      if (bytes.length > 25 * 1024 * 1024) throw ApiException('File must be under 25 MB.');
      up = await api.upload(bytes, fileName ?? 'file', 'submission');
    }
    final old = submissionFor(s(a['id']));
    final rec = {
      'id': old?['id'] ?? uid('SUB'), 'email': me!['email'], 'name': me!['name'], 'pid': st['program'], 'aid': a['id'], 'title': a['title'],
      'link': link.trim(), 'file': up != null ? up['name'] : (old?['file'] ?? ''), 'fileId': up != null ? up['id'] : (old?['fileId'] ?? ''),
      'note': note.trim().isEmpty ? '—' : note.trim(), 'date': todayIso(), 'status': 'Submitted', 'marks': null, 'feedback': ''
    };
    await _sync({'changes': {'submissions': {'upsert': [rec], 'del': []}}});
    _put('submissions', rec);
    notifyListeners();
  }

  Future<void> uploadDocument(String type, String title, Uint8List bytes, String fileName) async {
    if (bytes.length > 10 * 1024 * 1024) throw ApiException('File must be under 10 MB.');
    final up = await api.upload(bytes, fileName, 'document');
    final rec = {
      'id': uid('DOC'), 'email': me!['email'], 'name': me!['name'], 'type': type, 'title': title.trim().isEmpty ? up['name'] : title.trim(),
      'fileId': up['id'], 'fileName': up['name'], 'size': up['size'], 'date': todayIso(), 'status': 'Pending review', 'note': ''
    };
    await _sync({'changes': {'documents': {'upsert': [rec], 'del': []}}});
    _put('documents', rec);
    notifyListeners();
  }

  Future<void> deleteDocument(String id) async {
    await _sync({'changes': {'documents': {'upsert': [], 'del': [id]}}});
    state['documents'] = col('documents').where((d) => d['id'] != id).toList();
    notifyListeners();
  }

  Future<void> applyJob(J job) async {
    final rec = {'id': uid('JA'), 'email': me!['email'], 'name': me!['name'], 'jobId': job['id'], 'date': todayIso(), 'status': 'Applied'};
    await _sync({'changes': {'jobApps': {'upsert': [rec], 'del': []}}});
    _put('jobApps', rec);
    notifyListeners();
  }

  bool appliedTo(String jobId) => col('jobApps').any((a) => a['email'] == me?['email'] && a['jobId'] == jobId);

  Future<void> requestCertificate() async {
    await _sync({'certReq': {'add': true}});
    final l = (state['certReq'] as List? ?? []).toList()..add(me!['email']);
    state['certReq'] = l;
    notifyListeners();
  }

  /// Check in / out: the server measures the distance to the centre.
  Future<J> checkin(String action, double lat, double lng, double accuracy) async {
    final r = await api.post('/api/checkin', {'action': action, 'lat': lat, 'lng': lng, 'accuracy': accuracy});
    if (r['rec'] is Map) _put('checkins', Map<String, dynamic>.from(r['rec'] as Map));
    notifyListeners();
    return r;
  }

  J? todayCheckin() {
    final today = _istDay();
    for (final c in col('checkins')) {
      if (c['email'] == me?['email'] && c['date'] == today) return c;
    }
    return null;
  }

  static String _istDay() {
    final d = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String istDay() => _istDay();

  // ---------- staff ----------
  Future<void> approveApplication(String id) async {
    await api.post('/api/admin/applications/$id/approve');
    await bootstrap();
  }

  Future<void> setApplicationStatus(J app, String status, {String reason = ''}) async {
    final rec = {...app, 'status': status, 'reason': reason};
    await _sync({'changes': {'applications': {'upsert': [rec], 'del': []}}});
    _put('applications', rec);
    notifyListeners();
  }

  Future<void> toggleMessage(J m) async {
    final rec = {...m, 'read': m['read'] != true};
    await _sync({'changes': {'messages': {'upsert': [rec], 'del': []}}});
    _put('messages', rec);
    notifyListeners();
  }

  Future<void> gradeSubmission(J sub, int marks, String feedback) async {
    final rec = {...sub, 'marks': marks, 'feedback': feedback, 'status': 'Evaluated'};
    await _sync({'changes': {'submissions': {'upsert': [rec], 'del': []}}});
    _put('submissions', rec);
    notifyListeners();
  }

  Future<void> postAnnouncement(String type, String title, String body, String prog) async {
    final rec = {'id': uid('N'), 'type': type, 'title': title, 'body': body, 'date': todayIso(), 'prog': prog, 'by': me?['email'] ?? ''};
    await _sync({'changes': {'announcements': {'upsert': [rec], 'del': []}}});
    _put('announcements', rec);
    notifyListeners();
  }

  // ---------- generic helpers for screens (staff tools use these) ----------
  /// Sends changes like the website does: {coll: {upsert: [...], del: [ids]}}. The server re-checks every change against the user's role.
  Future<void> syncChanges(Map<String, J> changes, {J extra = const {}}) async {
    await _sync({'changes': changes, ...extra});
  }

  /// Upsert one record on the server and in the local copy.
  Future<void> saveRecord(String coll, J rec) async {
    await _sync({'changes': {coll: {'upsert': [rec], 'del': []}}});
    _put(coll, rec);
    notifyListeners();
  }

  Future<void> deleteRecord(String coll, String id) async {
    await _sync({'changes': {coll: {'upsert': [], 'del': [id]}}});
    state[coll] = col(coll).where((x) => x['id'] != id).toList();
    notifyListeners();
  }

  /// Saves website settings blocks the way the web console does ('site', 'criteria' or 'content').
  Future<void> saveSettings({J? site, J? criteria, J? content}) async {
    await _sync({if (site != null) 'site': site, if (criteria != null) 'criteria': criteria, if (content != null) 'content': content});
    if (site != null) state['site'] = site;
    if (criteria != null) state['criteria'] = criteria;
    if (content != null) state['content'] = content;
    notifyListeners();
  }

  /// Calls an /api/admin/... endpoint, then reloads the data.
  Future<J> adminCall(String method, String path, [J? body]) async {
    final r = switch (method) {
      'POST' => await api.post(path, body ?? {}),
      'PUT' => await api.put(path, body ?? {}),
      'DELETE' => await api.delete(path),
      _ => await api.get(path),
    };
    if (method != 'GET') await bootstrap();
    return r;
  }

  // ---------- public ----------
  Future<String> apply(J form) async {
    final r = await api.post('/api/apply', form);
    return s(r['id']);
  }

  Future<J> track(String id, String email) => api.post('/api/track', {'id': id, 'email': email});
  Future<J> verify(String id) => api.get('/api/verify/${Uri.encodeComponent(id)}');
  Future<void> contact(String name, String email, String message) => api.post('/api/contact', {'name': name, 'email': email, 'message': message});
  Future<String> chat(List<J> messages) async => s((await api.post('/api/chat', {'messages': messages}))['reply']);
  Future<void> forgot(String email) => api.post('/api/forgot', {'email': email});
  Future<void> changePassword(String current, String next) => api.post('/api/password', {'current': current, 'password': next});
}
