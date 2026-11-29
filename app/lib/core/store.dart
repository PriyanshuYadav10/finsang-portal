import 'dart:math';
import 'package:flutter/foundation.dart';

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

  Future<void> init() async {
    await api.load();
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

  Future<String?> login(String email, String password) async {
    try {
      await api.post('/api/login', {'email': email.trim(), 'password': password});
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
