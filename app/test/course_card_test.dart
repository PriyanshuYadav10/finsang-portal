import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finsang_app/widgets/common.dart';

void main() {
  for (final scale in [1.0, 1.3, 1.6]) {
    testWidgets('course card does not overflow at text scale $scale', (t) async {
      final course = {'name': 'Software Development', 'short': 'Learn websites, mobile apps and artificial intelligence: HTML, CSS, JavaScript and more for a job-ready start.', 'cat': 'Technology', 'mode': 'Hybrid', 'months': 3, 'icon': '💻', 'color': '#dbe4ff'};
      await t.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Scaffold(body: Center(child: CourseCard(width: 262, height: 288, course: course, partner: {'short': 'GrainZap'}))),
        ),
      ));
      await t.pump();
      expect(tester_exception(t), isNull);
    });
  }
}

Object? tester_exception(WidgetTester t) => t.takeException();
