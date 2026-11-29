import 'dart:convert';
import 'dart:io';

import 'package:finsang_app/core/api.dart';
import 'package:finsang_app/core/store.dart';
import 'package:finsang_app/screens/public/info_screens.dart';
import 'package:finsang_app/screens/public/partners_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

AppStore withDefaults({J? content, http.Client? client}) {
  final st = AppStore(Api(client: client));
  st.defaults = Map<String, dynamic>.from(jsonDecode(File('assets/defaults.json').readAsStringSync()) as Map);
  st.state = {'site': {'fee': 19999, 'email': 'info@finsang.in'}, 'content': content ?? {}, 'programs': []};
  return st;
}

Widget host(Widget w, AppStore st) => ChangeNotifierProvider.value(value: st, child: MaterialApp(home: w));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('website content falls back to the built-in text and admin edits win', () {
    final st = withDefaults();
    expect(st.partners.length, greaterThanOrEqualTo(4));
    expect(st.partners.first['id'], 'finsang');
    expect((st.cms['faqs'] as List).length, greaterThanOrEqualTo(9));
    expect(st.fx('{count} tracks for {fee}'), '5+ tracks for ₹19,999');

    final edited = withDefaults(content: {
      'partners': [
        {'id': 'finsang', 'name': 'Finsang', 'role': 'Organizer'},
        {'id': 'newco', 'name': 'NewCo', 'short': 'NewCo', 'role': 'Hiring Partner', 'web': 'https://newco.in', 'logo': 'data:image/png;base64,AAAA'},
      ],
      'hero': {'title': 'Custom headline'},
    });
    expect(edited.partners.length, 2);
    expect(edited.partners[1]['role'], 'Hiring Partner');
    expect(edited.partners.first['logo'], isNotEmpty, reason: 'a default logo is filled in for known partners');
    expect((edited.cms['hero'] as Map)['title'], 'Custom headline');
    expect((edited.cms['hero'] as Map)['lead'], isNotEmpty, reason: 'untouched fields keep the default');
  });

  test('switching track saves the student record', () async {
    final bodies = <J>[];
    final client = MockClient((req) async {
      if (req.url.path == '/api/sync') bodies.add(jsonDecode(req.body) as J);
      return http.Response(jsonEncode({'ok': true}), 200);
    });
    final st = withDefaults(client: client)
      ..me = {'email': 'a@x.dev', 'name': 'A', 'role': 'student'}
      ..state = {'students': [{'id': 'S1', 'email': 'a@x.dev', 'program': 'p1'}], 'programs': []};
    await st.switchProgram('p2');
    final rec = (((bodies.single['changes'] as Map)['students'] as Map)['upsert'] as List).first as Map;
    expect(rec['program'], 'p2');
    expect(st.studentRec()!['program'], 'p2');
  });

  test('notifications list pending work for students and queues for staff', () {
    final st = withDefaults()
      ..me = {'email': 'a@x.dev', 'name': 'A', 'role': 'student'}
      ..state = {
        'students': [{'id': 'S1', 'email': 'a@x.dev', 'program': 'p1'}],
        'programs': [{'id': 'p1', 'assignments': [{'id': 'a1', 'title': 'Late task', 'due': '2020-01-01', 'marks': 10}]}],
        'announcements': [{'id': 'N1', 'title': 'Welcome', 'type': 'General', 'prog': 'all'}],
        'submissions': [],
      };
    final n = st.notifications();
    expect(n.any((x) => x.$2 == 'Late task' && x.$1 == '⏰'), isTrue);
    expect(n.any((x) => x.$2 == 'Welcome'), isTrue);
    final staff = withDefaults()
      ..me = {'role': 'admin', 'perms': ['*']}
      ..state = {'applications': [{'id': 'APP-1', 'name': 'Meera', 'status': 'Pending', 'program': 'p1'}], 'messages': [{'id': 'M1', 'read': false}], 'submissions': [], 'students': [], 'programs': []};
    expect(staff.notifications().any((x) => x.$2.contains('Meera')), isTrue);
    expect(staff.notifications().any((x) => x.$2.contains('unread message')), isTrue);
  });

  testWidgets('partners screen shows every partner and the enquiry form', (t) async {
    await t.binding.setSurfaceSize(const Size(420, 4000));
    final st = withDefaults();
    await t.pumpWidget(host(const PartnersScreen(), st));
    await t.pumpAndSettle();
    expect(find.textContaining('organizations, one program'), findsOneWidget);
    expect(find.text('GrainZap'), findsWidgets);
    expect(find.text('SEND ENQUIRY'), findsOneWidget);
    await t.binding.setSurfaceSize(null);
  });

  testWidgets('about, faq and legal screens render the website text', (t) async {
    await t.binding.setSurfaceSize(const Size(420, 3000));
    final st = withDefaults();
    await t.pumpWidget(host(const FaqScreen(), st));
    await t.pumpAndSettle();
    expect(find.text('Is this a guaranteed job program?'), findsOneWidget);
    await t.pumpWidget(host(const LegalScreen(privacy: true), st));
    await t.pumpAndSettle();
    expect(find.text('Information we collect'), findsOneWidget);
    await t.pumpWidget(host(const AboutScreen(), st));
    await t.pumpAndSettle();
    expect(find.text('What guides us'), findsOneWidget);
    await t.binding.setSurfaceSize(null);
  });
}
