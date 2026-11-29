import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Shown once, the first time the app opens.
class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  final ctrl = PageController();
  int page = 0;

  static const slides = [
    ('🎓', 'One program,\n5+ career tracks', 'Software, design, marketing, banking, e commerce and entrepreneurship. One fee unlocks them all.'),
    ('🚀', 'Learn by doing', 'Short video lessons, quizzes and real assignments with mentor feedback. Modules unlock as you grow.'),
    ('🏅', 'Certified and career-ready', 'Earn a verifiable certificate, build your profile and get placement assistance from our partners.'),
  ];

  @override
  Widget build(BuildContext context) {
    final last = page == slides.length - 1;
    return Scaffold(
      backgroundColor: C.ink,
      body: Container(
        decoration: const BoxDecoration(gradient: C.inkGrad),
        child: Stack(children: [
          const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: OrbitPainter()))),
          SafeArea(
            child: Column(children: [
              Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => context.read<AppStore>().finishIntro(), child: const Text('SKIP', style: TextStyle(color: Color(0xFFA9A79D), fontWeight: FontWeight.w800, letterSpacing: 1)))),
              Expanded(
                child: PageView.builder(
                  controller: ctrl,
                  itemCount: slides.length,
                  onPageChanged: (i) => setState(() => page = i),
                  itemBuilder: (c, i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      TweenAnimationBuilder<double>(
                        key: ValueKey(i),
                        tween: Tween(begin: 0.6, end: 1),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.elasticOut,
                        builder: (c, v, ch) => Transform.scale(scale: v, alignment: Alignment.centerLeft, child: ch),
                        child: Container(
                          width: 120,
                          height: 120,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(gradient: C.goldGrad, borderRadius: BorderRadius.circular(36), boxShadow: [BoxShadow(color: C.gold.withValues(alpha: 0.35), blurRadius: 40, offset: const Offset(0, 16))]),
                          child: Text(slides[i].$1, style: const TextStyle(fontSize: 58)),
                        ),
                      ),
                      const Gap(34),
                      Text(slides[i].$2, style: Theme.of(context).textTheme.headlineLarge?.copyWith(color: Colors.white, height: 1.15)),
                      const Gap(14),
                      Text(slides[i].$3, style: const TextStyle(color: Color(0xFFBDBAB0), fontSize: 16, height: 1.55)),
                    ]),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(30, 0, 30, 26),
                child: Row(children: [
                  for (var i = 0; i < slides.length; i++)
                    AnimatedContainer(duration: const Duration(milliseconds: 250), margin: const EdgeInsets.only(right: 7), width: i == page ? 28 : 8, height: 8, decoration: BoxDecoration(color: i == page ? C.gold : Colors.white24, borderRadius: BorderRadius.circular(8))),
                  const Spacer(),
                  SizedBox(
                    width: 150,
                    child: GoldButton(
                      text: last ? 'GET STARTED' : 'NEXT',
                      onTap: () => last ? context.read<AppStore>().finishIntro() : ctrl.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
