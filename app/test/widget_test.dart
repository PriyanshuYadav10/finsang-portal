import 'package:finsang_app/core/api.dart';
import 'package:finsang_app/core/store.dart';
import 'package:finsang_app/screens/auth/login_screen.dart';
import 'package:finsang_app/screens/public/finder_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget host(Widget child, AppStore st) => ChangeNotifierProvider.value(value: st, child: MaterialApp(home: child));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('login screen asks for email and password', (t) async {
    await t.pumpWidget(host(const LoginScreen(), AppStore(Api())));
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    await t.tap(find.text('LOG IN'));
    await t.pump();
    expect(find.text('Enter your email and password.'), findsOneWidget);
  });

  testWidgets('track finder walks through four questions to a result', (t) async {
    final st = AppStore(Api());
    st.state = {
      'programs': [
        {'id': 'software-development', 'name': 'Software Development', 'icon': '💻', 'short': 'Code.', 'months': 3, 'mode': 'Hybrid'},
        {'id': 'digital-marketing', 'name': 'Digital Marketing', 'icon': '📈', 'short': 'Grow.', 'months': 3, 'mode': 'Hybrid'},
      ],
      'site': {'fee': 17999},
    };
    await t.pumpWidget(host(const FinderScreen(), st));
    for (var i = 0; i < 4; i++) {
      expect(find.text('QUESTION ${i + 1} OF 4'), findsOneWidget);
      await t.tap(find.text(kFinder[i].$2[0].$1));
      await t.pump();
    }
    expect(find.text('We suggest Software Development'), findsOneWidget);
  });
}
