// Runs the app's data layer against a running portal (Node or PHP) with demo data.
//   LIVE_URL=http://127.0.0.1:3300 flutter test test/live_api_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:finsang_app/core/api.dart';
import 'package:finsang_app/core/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final url = Platform.environment['LIVE_URL'];
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null; // allow real network in this test
  SharedPreferences.setMockInitialValues({});

  test('student journey against the real server', () async {
    final st = AppStore(Api());
    await st.api.setBaseUrl(url!);
    await st.bootstrap();
    expect(st.programs.length, greaterThanOrEqualTo(5), reason: 'public programs load without login');

    expect(await st.login('student@finsang.demo', 'wrong-password'), isNotNull);
    expect(await st.login('student@finsang.demo', 'demo123'), isNull);
    expect(st.isStudent, isTrue);
    final me = st.studentRec()!;
    final pid = s(me['program']);
    expect(st.videosOf(pid), isNotEmpty);

    // mark a lesson done, reload from the server, and see it stuck
    final vid = s(st.videosOf(pid).last['id']);
    await st.setLesson(vid, true);
    await st.bootstrap();
    expect(st.lessonDone(vid), isTrue);

    // save a quiz result
    final before = st.col('results').length;
    await st.saveResult('Live test quiz', 3, 4, 'Practice');
    await st.bootstrap();
    expect(st.col('results').length, before + 1);

    // submit an assignment with a file, then check the server kept it
    final a = st.assignmentsOf(pid).last;
    await st.submitAssignment(a, link: 'https://example.com/work', note: 'from the app', bytes: Uint8List.fromList(utf8.encode('hello')), fileName: 'work.txt');
    await st.bootstrap();
    final sub = st.submissionFor(s(a['id']))!;
    expect(sub['status'], 'Submitted');
    expect(s(sub['fileId']), isNotEmpty);
    final bytes = await st.api.getBytes('/api/files/${sub['fileId']}');
    expect(utf8.decode(bytes), 'hello');

    // upload then delete a document
    await st.uploadDocument('ID proof', 'App test ID', Uint8List.fromList(utf8.encode('%PDF-1.4 test')), 'id.pdf');
    await st.bootstrap();
    final doc = st.col('documents').firstWhere((d) => d['title'] == 'App test ID');
    expect(doc['status'], 'Pending review');
    await st.deleteDocument(s(doc['id']));
    await st.bootstrap();
    expect(st.col('documents').any((d) => d['title'] == 'App test ID'), isFalse);

    // check-in outside the radius is refused with a clear message, or the centre is not set yet
    try {
      await st.checkin('in', 10.0, 10.0, 5);
      fail('check-in far away must fail');
    } on ApiException catch (e) {
      expect(e.message, anyOf(contains('not set'), contains('Move within')));
    }

    // an application can be tracked with the right id and email only
    await st.logout();
    expect(st.loggedIn, isFalse);
    try {
      await st.track('APP-0000-0000', 'nobody@example.com');
      fail('unknown application must 404');
    } on ApiException catch (e) {
      expect(e.status, 404);
    }
  }, skip: url == null ? 'set LIVE_URL to run' : false);

  test('admin and teacher can sign in and see the right data', () async {
    final st = AppStore(Api());
    await st.api.setBaseUrl(url!);
    expect(await st.login('admin@finsang.demo', 'admin123'), isNull);
    expect(st.role, 'admin');
    expect(st.can('anything'), isTrue);
    expect(st.col('applications'), isNotEmpty);
    await st.logout();
    expect(await st.login('trainer@finsang.demo', 'trainer123'), isNull);
    expect(st.isTeacher, isTrue);
    expect(st.col('students'), isNotEmpty);
  }, skip: url == null ? 'set LIVE_URL to run' : false);
}
