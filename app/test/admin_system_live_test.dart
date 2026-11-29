// Runs the admin/teacher store calls against a real portal.
//   LIVE_URL=http://127.0.0.1:3322 flutter test test/admin_system_live_test.dart
import 'dart:io';

import 'package:finsang_app/core/api.dart';
import 'package:finsang_app/core/store.dart';
import 'package:finsang_app/screens/staff/admin_reports.dart';
import 'package:finsang_app/screens/staff/admin_settings.dart';
import 'package:finsang_app/screens/staff/admin_staff.dart';
import 'package:finsang_app/screens/staff/mark_attendance.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final url = Platform.environment['LIVE_URL'];
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  SharedPreferences.setMockInitialValues({});

  test('admin: staff, settings, mail, attendance, reports', () async {
    final st = AppStore(Api());
    await st.api.setBaseUrl(url!);
    expect(await st.login('admin@finsang.demo', 'admin123'), isNull);
    expect(st.role, 'admin');

    // staff: create, edit perms, delete
    final email = 'tmp${DateTime.now().millisecondsSinceEpoch}@test.dev';
    final pid = s(st.programs.first['id']);
    await st.saveStaffUser(name: 'Tmp Teacher', email: email, role: 'trainer', password: 'tmp-password-1', programs: [pid], perms: ['students', 'attendance']);
    var u = st.col('users').firstWhere((x) => x['email'] == email);
    expect(staffAccessOf(u), ['students', 'attendance']);
    expect((u['programs'] as List).contains(pid), isTrue);
    await st.saveStaffUser(id: n(u['id']), name: 'Tmp Teacher 2', role: 'trainer', perms: ['students', 'content', 'assignments'], programs: [pid]);
    u = st.col('users').firstWhere((x) => x['email'] == email);
    expect(s(u['name']), 'Tmp Teacher 2');
    expect(staffAccessOf(u), ['students', 'content', 'assignments']);
    await st.saveStaffUser(id: n(u['id']), name: 'Tmp Teacher 2', role: 'hr', perms: ['reports'], sendRole: true);
    u = st.col('users').firstWhere((x) => x['email'] == email);
    expect(s(u['role']), 'hr');
    expect(staffAccessOf(u), ['reports']);
    await st.deleteStaffUser(n(u['id']));
    expect(st.col('users').any((x) => x['email'] == email), isFalse);
    final me = st.col('users').firstWhere((x) => x['email'] == 'admin@finsang.demo');
    await expectLater(st.deleteStaffUser(n(me['id'])), throwsA(isA<ApiException>()));

    // settings
    await st.saveSiteFields({'applicationsOpen': false, 'fee': 12345, 'mrp': 40000});
    await st.saveCriteria(70, 55, 80);
    await st.saveAttendanceLocation(name: 'Test centre', lat: 26.9124, lng: 75.7873, radius: 150);
    await st.bootstrap();
    expect(st.site['applicationsOpen'], false);
    expect(st.fee, 12345);
    expect(st.mrp, 40000);
    expect(n(st.criteria['progress']), 70);
    expect(n(st.criteria['attendance']), 80);
    expect(st.site['attName'], 'Test centre');
    expect((st.site['attLat'] as num).toDouble(), closeTo(26.9124, 1e-6));
    expect(n(st.site['attRadius']), 150);
    await st.saveSiteFields({'applicationsOpen': true});
    await st.bootstrap();
    expect(st.site['applicationsOpen'], true);
    expect(st.site['attName'], 'Test centre', reason: 'full site object keeps other fields');
    await expectLater(st.saveAttendanceLocation(name: 'x', lat: 200, lng: 0, radius: 100), throwsA(isA<ApiException>()));

    // mail
    final m = await st.loadMail();
    expect(m.containsKey('configured'), isTrue);
    expect(m['rows'], isA<List>());
    final m2 = await st.setMailEnabled(m, false);
    expect(asMap(m2['settings'])['enabled'], false);
    final m3 = await st.setMailEnabled(m2, true);
    expect(asMap(m3['settings'])['enabled'], true);
    if (m['configured'] != true) {
      await expectLater(st.sendMailTest('a@b.co'), throwsA(isA<ApiException>()));
    }
    expect((await st.runMailNow()).containsKey('rows'), isTrue);

    // attendance
    final studs = st.col('students');
    final prog = studs.map((x) => s(x['program'])).firstWhere((p) => studs.any((x) => x['program'] == p));
    final list = st.studentsOfProgram(prog);
    final first = s(list.first['email']);
    final before = {for (final x in list) s(x['email']): n(x['attendance'])};
    final logBefore = st.col('attendanceLog').length;
    final rec = await st.markAttendance(prog, todayIso(), {first});
    expect(rec['present'], [first]);
    expect(st.col('attendanceLog').length, logBefore + 1);
    expect(st.col('attendanceLog').any((l) => l['id'] == rec['id'] && l['pid'] == prog), isTrue);
    for (final x in st.studentsOfProgram(prog)) {
      final e = s(x['email']), b = before[e]!;
      expect(n(x['attendance']), e == first ? (b + 1).clamp(0, 100) : (b - 3).clamp(0, 100), reason: e);
    }

    // reports
    final r = st.computeReport();
    expect(r.students, studs.length);
    expect(r.programs.length, st.programs.length);
    expect(r.programs.fold<int>(0, (a, p) => a + p.students), studs.length);

    // a teacher only sees assigned programs
    await st.logout();
    expect(await st.login('trainer@finsang.demo', 'trainer123'), isNull);
    final mine = st.attendancePrograms();
    expect(mine.map((p) => p['id']).toSet(), (st.me!['programs'] as List).map((e) => e.toString()).toSet());
    if (mine.isNotEmpty) {
      final tp = s(mine.first['id']);
      if (st.studentsOfProgram(tp).isNotEmpty) {
        final tr = await st.markAttendance(tp, todayIso(), {});
        expect(tr['present'], isEmpty);
      }
    }
  }, skip: url == null ? 'set LIVE_URL to run' : false);
}
