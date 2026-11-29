// Content-management calls against a running portal (Node or PHP) with demo data.
//   LIVE_URL=http://127.0.0.1:3323 flutter test test/admin_content_live_test.dart
import 'dart:io';

import 'package:finsang_app/core/api.dart';
import 'package:finsang_app/core/store.dart';
import 'package:finsang_app/screens/staff/admin_content.dart';
import 'package:finsang_app/screens/staff/admin_programs.dart';
import 'package:finsang_app/screens/staff/admin_website.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final url = Platform.environment['LIVE_URL'];
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  SharedPreferences.setMockInitialValues({});

  test('programs and learning content persist', () async {
    final st = AppStore(Api());
    await st.api.setBaseUrl(url!);
    expect(await st.login('admin@finsang.demo', 'admin123'), isNull);
    final first = st.programs.first;
    final pid = s(first['id']);
    final origName = s(first['name']), origMentor = s(first['mentor']), wasPublished = first['published'] != false;

    // toggle publish
    await st.setProgramPublished(pid, !wasPublished);
    await st.bootstrap();
    expect(st.program(pid)!['published'] != false, !wasPublished);
    await st.setProgramPublished(pid, wasPublished);

    // edit a field, other data stays
    final modsBefore = st.modulesOf(pid).length;
    await st.updateProgramFields(pid, {'mentor': 'Test Mentor', 'skills': ['A', 'B']});
    await st.bootstrap();
    expect(st.program(pid)!['mentor'], 'Test Mentor');
    expect(st.program(pid)!['skills'], ['A', 'B']);
    expect(st.modulesOf(pid).length, modsBefore);
    expect(st.program(pid)!['name'], origName);

    // module + lesson + material + assignment + question
    final mid = await st.addModule(pid, 'Live test module');
    await st.saveLesson(pid, mid, {'id': '', 'title': 'Live lesson', 'url': 'https://example.com/v', 'dur': '12', 'desc': 'd'});
    await st.saveMaterial(pid, mid, {'id': '', 'title': 'Live notes', 'type': 'LINK', 'url': 'https://example.com/n'});
    await st.saveAssignment(pid, {'id': '', 'title': 'Live assignment', 'desc': 'do it', 'due': '2031-01-31', 'marks': '40'});
    await st.saveQuestion(pid, {'id': '', 'q': 'Live question?', 'opts': ['one', 'two', 'three'], 'a': 2, 'mid': mid});
    await st.bootstrap();
    final m = st.modulesOf(pid).firstWhere((x) => x['id'] == mid);
    expect(m['title'], 'Live test module');
    expect(asList(m['videos']).single['title'], 'Live lesson');
    expect(asList(m['videos']).single['dur'], 12);
    expect(asList(m['docs']).single['type'], 'LINK');
    final a = st.assignmentsOf(pid).firstWhere((x) => x['title'] == 'Live assignment');
    expect(a['marks'], 40);
    final q = asList(st.program(pid)!['quiz']).firstWhere((x) => x['q'] == 'Live question?');
    expect(q['a'], 2);
    expect(q['mid'], mid);

    // edit lesson in place, reorder, validation errors
    await st.saveLesson(pid, mid, {'id': asList(m['videos']).single['id'], 'title': 'Renamed lesson', 'url': '', 'dur': '5', 'desc': ''});
    await st.moveModule(pid, mid, -1);
    await st.bootstrap();
    expect(st.modulesOf(pid).indexWhere((x) => x['id'] == mid), modsBefore - 1);
    expect(asList(st.modulesOf(pid)[modsBefore - 1]['videos']).single['title'], 'Renamed lesson');
    await expectLater(st.saveQuestion(pid, {'q': 'x', 'opts': ['only one'], 'a': 0}), throwsA(isA<ApiException>()));
    await expectLater(st.saveLesson(pid, mid, {'id': '', 'title': 'x', 'url': 'ftp://nope'}), throwsA(isA<ApiException>()));

    // clean up the content we added, and restore the program
    await st.deleteContentItem(pid, 'assignment', s(a['id']));
    await st.deleteContentItem(pid, 'module', mid);
    await st.updateProgramFields(pid, {'mentor': origMentor, 'skills': first['skills']});
    await st.bootstrap();
    expect(st.modulesOf(pid).length, modsBefore);
    expect(st.program(pid)!['mentor'], origMentor);
    expect(asList(st.program(pid)!['quiz']).any((x) => x['q'] == 'Live question?'), isFalse);

    // create and delete a program
    final nid = await st.createProgram({'name': 'Live Test Program', 'short': 'Temporary'});
    expect(nid, 'live-test-program');
    await st.bootstrap();
    expect(st.modulesOf(nid), hasLength(1));
    await st.removeProgram(nid);
    await st.bootstrap();
    expect(st.program(nid), isNull);

    // deleting a program with enrolled students is refused with the server message
    final enrolled = st.programs.firstWhere((p) => st.enrolledIn(s(p['id'])) > 0);
    try {
      await st.removeProgram(s(enrolled['id']));
      fail('must refuse');
    } on ApiException catch (e) {
      expect(e.message, contains('enrolled'));
    }
  }, skip: url == null ? 'set LIVE_URL to run' : false);

  test('teacher can edit content of own program only', () async {
    final st = AppStore(Api());
    await st.api.setBaseUrl(url!);
    expect(await st.login('trainer@finsang.demo', 'trainer123'), isNull);
    final mine = st.editablePrograms();
    expect(mine, isNotEmpty);
    expect(mine.length, lessThanOrEqualTo(st.programs.length));
    final pid = s(mine.first['id']);
    final mid = await st.addModule(pid, 'Teacher module');
    await st.bootstrap();
    expect(st.modulesOf(pid).any((x) => x['id'] == mid), isTrue);
    await st.deleteContentItem(pid, 'module', mid);
    await st.bootstrap();
    expect(st.modulesOf(pid).any((x) => x['id'] == mid), isFalse);
  }, skip: url == null ? 'set LIVE_URL to run' : false);

  test('website content saves through settings', () async {
    final st = AppStore(Api());
    await st.api.setBaseUrl(url!);
    expect(await st.login('admin@finsang.demo', 'admin123'), isNull);
    final origContent = Map<String, dynamic>.from(st.content), origSite = Map<String, dynamic>.from(st.site);

    final partners = asList(st.content['partners']).isEmpty
        ? [<String, dynamic>{'id': 'finsang', 'name': 'Finsang 360°', 'short': 'Finsang', 'mono': 'F', 'color': '#9a7a2e', 'role': 'Organizer', 'web': '', 'logo': '', 'wide': false, 'desc': 'd', 'contrib': <String>[]}]
        : asList(st.content['partners']);
    await expectLater(st.savePartners([{...partners.first, 'id': 'x'}]), throwsA(isA<ApiException>())); // no finsang
    await st.savePartners([
      ...partners,
      {'id': 'live-test', 'name': 'Live Test Co', 'short': 'LT', 'mono': 'LT', 'color': '#112233', 'role': 'Tester', 'web': 'https://example.com', 'logo': '', 'wide': false, 'desc': 'desc', 'contrib': ['One', 'Two']}
    ].take(8).toList());
    await st.saveStories([
      {'name': 'Asha', 'city': 'Pune', 'track': 'Banking', 'role': 'Analyst', 'quote': 'Great program.'},
      {'name': '', 'quote': 'dropped'},
    ]);
    await st.saveFaqs([
      {'q': 'Live question?', 'a': 'Live answer.'}
    ]);
    await st.saveOfferBar(true, 'Live offer', 'Apply');
    await st.saveHero('Eyebrow', 'Live headline', 'Gold', 'Lead text');
    await st.saveContact(email: 'live@example.com', phone: '+91 99999 00000', address: 'Live address', note: 'Call you back');
    await st.saveFooter('Live footer');

    final fresh = AppStore(Api());
    await fresh.api.setBaseUrl(url);
    await fresh.bootstrap();
    final c = fresh.content;
    expect(asList(c['partners']).any((p) => p['id'] == 'live-test' && (p['contrib'] as List).length == 2), isTrue);
    expect(asList(c['partners']).any((p) => p['id'] == 'finsang'), isTrue);
    expect(asList(c['stories']).single['name'], 'Asha');
    expect((c['faqs'] as List).single, ['Live question?', 'Live answer.']);
    expect((c['announcement'] as Map)['text'], 'Live offer');
    expect((c['hero'] as Map)['title'], 'Live headline');
    expect((c['contact'] as Map)['note'], 'Call you back');
    expect((c['footer'] as Map)['about'], 'Live footer');
    expect(fresh.site['email'], 'live@example.com');
    expect(fresh.site['fee'], origSite['fee'], reason: 'site settings are sent in full');

    // restore: content without the sections we touched is exactly what saveSettings sends
    await st.saveSettings(site: origSite, content: origContent);
    await fresh.bootstrap();
    expect(asList(fresh.content['stories']).length, asList(origContent['stories']).length);
    expect(fresh.site['email'], origSite['email']);
  }, skip: url == null ? 'set LIVE_URL to run' : false);
}
