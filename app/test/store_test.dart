import 'dart:convert';

import 'package:finsang_app/core/api.dart';
import 'package:finsang_app/core/store.dart';
import 'package:finsang_app/screens/public/finder_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

AppStore storeWith(J state, {J? me, http.Client? client}) {
  final st = AppStore(Api(client: client));
  st.me = me ?? {'email': 'a@x.dev', 'name': 'Aarav Sharma', 'role': 'student', 'perms': []};
  st.state = state;
  return st;
}

J sampleState() => {
      'programs': [
        {
          'id': 'p1',
          'name': 'Software Development',
          'modules': [
            {'id': 'm1', 'title': 'Basics', 'videos': [{'id': 'v1', 'title': 'One'}, {'id': 'v2', 'title': 'Two'}]},
            {'id': 'm2', 'title': 'Advanced', 'videos': [{'id': 'v3', 'title': 'Three'}]},
          ],
          'assignments': [{'id': 'a1', 'title': 'Task', 'marks': 50, 'due': '2020-01-01'}],
          'quiz': [{'id': 'q1', 'mid': 'm2', 'q': 'Q?', 'opts': ['a', 'b'], 'a': 1}],
        },
      ],
      'students': [{'id': 'S1', 'email': 'a@x.dev', 'name': 'Aarav Sharma', 'program': 'p1', 'dyn': true}],
      'watched': {'a@x.dev': {'v1': true}},
      'submissions': [{'id': 's1', 'email': 'a@x.dev', 'pid': 'p1', 'aid': 'a1', 'status': 'Evaluated', 'marks': 40}],
      'results': [{'id': 'r1', 'email': 'a@x.dev', 'pid': 'p1', 'score': 3, 'total': 4}],
      'documents': [],
      'criteria': {'progress': 50, 'score': 60},
      'site': {'fee': 17999},
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('progress counts watched lessons and submissions', () {
    final st = storeWith(sampleState());
    // 1 of 3 lessons watched + 1 of 1 assignments submitted = 2 of 4
    expect(st.progressOf(st.studentRec()!), 50);
  });

  test('score averages quizzes and evaluated assignments', () {
    final st = storeWith(sampleState());
    // quiz 75%, assignment 40/50 = 80% -> 78 (rounded 77.5)
    expect(st.scoreOf(st.studentRec()!), 78);
  });

  test('eligibility compares against the criteria', () {
    final st = storeWith(sampleState());
    final e = st.eligibility(st.studentRec()!);
    expect(e.progressOk, isTrue);
    expect(e.scoreOk, isTrue);
    expect(e.ok, isTrue);
    st.state['criteria'] = {'progress': 90, 'score': 60};
    expect(st.eligibility(st.studentRec()!).ok, isFalse);
  });

  test('modules unlock one after another', () {
    final st = storeWith(sampleState());
    var m = st.moduleStates('p1');
    expect(m[0].locked, isFalse);
    expect(m[0].complete, isFalse);
    expect(m[1].locked, isTrue);
    expect(st.lessonLocked('p1', 'v3'), isTrue);
    (st.state['watched'] as Map)['a@x.dev'] = {'v1': true, 'v2': true};
    m = st.moduleStates('p1');
    expect(m[0].complete, isTrue);
    expect(m[1].locked, isFalse);
  });

  test('assignment status: overdue when past due and not submitted', () {
    final st = storeWith(sampleState());
    st.state['submissions'] = [];
    expect(st.assignmentStatus({'id': 'a1', 'due': '2020-01-01'}), 'Overdue');
    expect(st.assignmentStatus({'id': 'a1', 'due': '2999-01-01'}), 'Pending');
  });

  test('profile completeness needs ID, photo, a marksheet and a resume', () {
    final st = storeWith(sampleState());
    expect(st.profileInfo().percent, 0);
    st.state['documents'] = [
      {'email': 'a@x.dev', 'type': 'ID proof', 'status': 'Pending review'},
      {'email': 'a@x.dev', 'type': 'Photograph', 'status': 'Pending review'},
      {'email': 'a@x.dev', 'type': '12th marksheet', 'status': 'Rejected'},
      {'email': 'a@x.dev', 'type': 'Resume / CV', 'status': 'Verified'},
    ];
    final p = st.profileInfo();
    expect(p.percent, 100);
    expect(p.complete, isTrue);
    expect(p.rejected, 1);
  });

  test('rupees uses Indian digit grouping', () {
    final st = storeWith(sampleState());
    expect(st.rupees(999), '₹999');
    expect(st.rupees(17999), '₹17,999');
    expect(st.rupees(250000), '₹2,50,000');
    expect(st.rupees(10000000), '₹1,00,00,000');
  });

  test('staff access follows perms; admin can do everything', () {
    final hr = storeWith({}, me: {'role': 'hr', 'perms': ['students', 'inbox']});
    expect(hr.can('students'), isTrue);
    expect(hr.can('settings'), isFalse);
    final admin = storeWith({}, me: {'role': 'admin', 'perms': ['*']});
    expect(admin.can('anything'), isTrue);
  });

  test('track finder ranks the best match first and keeps order on ties', () {
    const ids = ['software-development', 'digital-marketing', 'ui-ux-designing', 'sales-business-development', 'ecommerce-management', 'entrepreneurship'];
    // code, solve a problem, tech job, projects -> software development
    expect(rankTracks(ids, [0, 0, 0, 0]).first, 'software-development');
    // content, campaign, marketing role, case studies -> digital marketing
    expect(rankTracks(ids, [2, 2, 2, 2]).first, 'digital-marketing');
    // run a business, orders, own business, role-play -> entrepreneurship or ecommerce
    expect(['entrepreneurship', 'ecommerce-management'], contains(rankTracks(ids, [4, 4, 4, 1]).first));
    // no answers: original order
    expect(rankTracks(ids, []), ids);
  });

  test('api keeps the session cookie and sends it back', () async {
    final seen = <String>[];
    final client = MockClient((req) async {
      seen.add('${req.method} ${req.url.path} cookie=${req.headers['Cookie'] ?? ''}');
      if (req.url.path == '/api/login') {
        return http.Response(jsonEncode({'me': {'email': 'a@x.dev', 'role': 'student'}}), 200, headers: {'set-cookie': 'fs_sid=abc123; HttpOnly; Path=/'});
      }
      if (req.url.path == '/api/bootstrap') {
        return http.Response(jsonEncode({'me': {'email': 'a@x.dev', 'name': 'A', 'role': 'student'}, 'state': {'programs': []}}), 200);
      }
      return http.Response(jsonEncode({'error': 'Nope.'}), 403);
    });
    final st = AppStore(Api(client: client));
    expect(await st.login('a@x.dev', 'secret'), isNull);
    expect(st.loggedIn, isTrue);
    expect(seen.last, 'GET /api/bootstrap cookie=fs_sid=abc123');
    expect(() => st.api.post('/api/x'), throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Nope.')));
  });

  test('login returns the server message when it fails', () async {
    final client = MockClient((req) async => http.Response(jsonEncode({'error': 'Invalid email or password.'}), 401));
    final st = AppStore(Api(client: client));
    expect(await st.login('a@x.dev', 'bad'), 'Invalid email or password.');
    expect(st.loggedIn, isFalse);
  });

  test('marking a lesson and saving a result use the sync endpoint', () async {
    final bodies = <J>[];
    final client = MockClient((req) async {
      if (req.url.path == '/api/sync') bodies.add(jsonDecode(req.body) as J);
      return http.Response(jsonEncode({'ok': true}), 200);
    });
    final st = storeWith(sampleState(), client: client);
    await st.setLesson('v2', true);
    expect(bodies.first['watched'], {'v1': true, 'v2': true});
    expect(st.lessonDone('v2'), isTrue);
    await st.saveResult('Topic quiz', 3, 4, 'Practice');
    final rec = ((bodies.last['changes'] as Map)['results'] as Map)['upsert'][0] as Map;
    expect(rec['score'], 3);
    expect(rec['pid'], 'p1');
    expect(st.col('results').length, 2);
  });
}
