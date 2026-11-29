import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/api.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'screens/onboarding.dart';
import 'screens/public/public_shell.dart';
import 'screens/staff/staff_shell.dart';
import 'screens/student/student_shell.dart';
import 'widgets/common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore(Api());
  runApp(ChangeNotifierProvider.value(value: store, child: const FinsangApp()));
  store.init();
}

class FinsangApp extends StatelessWidget {
  const FinsangApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Finsang 360°',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const Root(),
      );
}

/// Chooses the right app for whoever is signed in: students, staff, or the public site.
class Root extends StatelessWidget {
  const Root({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    if (!st.ready) return const _Splash();
    if (!st.loggedIn) return st.introSeen ? const PublicShell() : const Onboarding();
    return st.isStudent ? const StudentShell() : const StaffShell();
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.ink,
        body: Container(
          decoration: const BoxDecoration(gradient: C.inkGrad),
          child: Stack(children: [
            const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: OrbitPainter()))),
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutBack,
                builder: (c, v, _) => Opacity(
                  opacity: v.clamp(0, 1),
                  child: Transform.scale(
                    scale: 0.7 + 0.3 * v,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(shape: BoxShape.circle, gradient: C.goldGrad, boxShadow: [BoxShadow(color: C.gold.withValues(alpha: 0.4), blurRadius: 50)]),
                        child: const Logo(size: 104),
                      ),
                      const Gap(22),
                      Text('Finsang 360°', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: C.goldBright)),
                      const Gap(6),
                      const Text('TOGETHER GROW', style: TextStyle(color: Color(0xFFA9A79D), letterSpacing: 4, fontSize: 11)),
                      const Gap(34),
                      const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: C.gold)),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
}
