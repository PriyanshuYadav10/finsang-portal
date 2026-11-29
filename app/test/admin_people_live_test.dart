// LIVE_URL=http://127.0.0.1:3321 flutter test test/admin_people_live_test.dart
import 'dart:io';

import 'package:finsang_app/core/api.dart';
import 'package:finsang_app/core/store.dart';
import 'package:finsang_app/screens/staff/admin_certs.dart';
import 'package:finsang_app/screens/staff/admin_placement.dart';
import 'package:finsang_app/screens/staff/admin_students.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final url = Platform.environment['LIVE_URL'];
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  SharedPreferences.setMockInitialValues({});

  test('admin people, certificates and placement', () async {
    final st = AppStore(Api());
    await st.api.setBaseUrl(url!);
    expect(await st.login('admin@finsang.demo', 'admin123'), isNull, reason: 'demo admin');
    expect(st.can('students'), isTrue);

    // add a student
    final email = 'live${DateTime.now().millisecondsSinceEpoch}@test.dev';
    final pid = s(st.programs.first['id']);
    await st.createStudent({'name': 'Live Student', 'email': email, 'program': pid, 'password': 'password-123', 'city': 'Pune', 'feeStatus': 'Pending'});
    var stu = st.studentRec(email)!;
    expect(stu['city'], 'Pune');

    // duplicate email is rejected
    await expectLater(st.createStudent({'name': 'Dup', 'email': email, 'program': pid, 'password': 'password-123'}), throwsA(isA<ApiException>()));

    // edit fee status
    await st.updateStudent(stu, {'feeStatus': 'Paid', 'feeRef': 'UPI-1', 'attendance': 90, 'college': 'ABC'});
    await st.bootstrap();
    stu = st.studentRec(email)!;
    expect(stu['feeStatus'], 'Paid');
    expect(stu['feeRef'], 'UPI-1');
    expect(n(stu['attendance']), 90);

    // reset password and log in as the student
    await st.resetStudentPassword(s(stu['id']), 'new-password-9');
    final s2 = AppStore(Api());
    await s2.api.setBaseUrl(url);
    expect(await s2.login(email, 'new-password-9'), isNull);
    expect(await s2.login(email, 'password-123'), isNotNull);

    // issue a certificate
    expect(st.certOf(email), isNull);
    final cert = await st.issueCertificate(email, 77);
    expect(s(cert['id']), startsWith('FSC-'));
    expect(st.certOf(email), isNotNull);
    await expectLater(st.issueCertificate(email, 77), throwsA(isA<ApiException>()), reason: 'only once');

    // job, applicant status, interview, employer
    final job = await st.saveJob({'title': 'Live Analyst', 'company': 'Acme', 'loc': 'Remote', 'type': 'Internship', 'prog': 'any', 'min': 50, 'desc': 'desc', 'elig': 'a\nb'});
    await st.bootstrap();
    expect(st.col('jobs').any((j) => j['id'] == job['id'] && (j['elig'] as List).length == 2), isTrue);
    await st.saveJob({'title': 'Live Analyst II', 'company': 'Acme', 'loc': 'Remote', 'type': 'Job', 'min': 55, 'desc': 'd'}, id: s(job['id']));
    expect(st.col('jobs').firstWhere((j) => j['id'] == job['id'])['title'], 'Live Analyst II');

    final emp = await st.saveEmployer({'name': 'Acme', 'contact': 'hr@acme.test', 'phone': '123'});
    await st.bootstrap();
    expect(st.col('employers').any((e) => e['id'] == emp['id']), isTrue);

    // a student applies, admin changes the status
    final sa = AppStore(Api());
    await sa.api.setBaseUrl(url);
    expect(await sa.login(email, 'new-password-9'), isNull);
    await sa.applyJob(job);
    await st.bootstrap();
    final app = st.col('jobApps').firstWhere((a) => a['jobId'] == job['id']);
    await st.setJobApplicantStatus(app, 'Shortlisted');
    await st.bootstrap();
    expect(st.col('jobApps').firstWhere((a) => a['id'] == app['id'])['status'], 'Shortlisted');
    final iv = await st.scheduleInterview(app, date: '2030-01-05');
    await st.bootstrap();
    expect(st.col('interviews').any((i) => i['id'] == iv['id']), isTrue);
    expect(st.col('jobApps').firstWhere((a) => a['id'] == app['id'])['status'], 'Interview Scheduled');
    await st.cancelInterview(s(iv['id']));
    await st.deleteJobApplicant(s(app['id']));
    await st.deleteJob(s(job['id']));
    await st.deleteEmployer(s(emp['id']));
    await st.bootstrap();
    expect(st.col('jobs').any((j) => j['id'] == job['id']), isFalse);
    expect(st.col('employers').any((e) => e['id'] == emp['id']), isFalse);
    expect(st.col('interviews').any((i) => i['id'] == iv['id']), isFalse);

    // delete the student (certificate stays)
    await st.deleteStudent(s(stu['id']));
    expect(st.studentRec(email), isNull);
    expect(st.certOf(email), isNotNull);
  }, skip: url == null ? 'set LIVE_URL' : false);
}
